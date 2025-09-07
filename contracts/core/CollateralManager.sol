// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "../oracle/PriceOracle.sol";

/**
 * @title CollateralManager
 * @dev Manages multiple collateral types and ratios for the stablecoin system
 * @notice This contract handles collateral deposits, withdrawals, and liquidations
 */
contract CollateralManager is Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;

    struct CollateralType {
        bool isActive;
        uint256 collateralRatio; // in basis points (15000 = 150%)
        uint256 liquidationRatio; // in basis points (12000 = 120%)
        uint256 totalDeposited;
        uint256 totalBorrowed;
        uint256 stabilityFee; // annual fee in basis points
        uint256 debtCeiling; // maximum debt allowed for this collateral type
    }

    struct UserPosition {
        uint256 collateralAmount;
        uint256 debtAmount;
        uint256 lastUpdate;
    }

    // Events
    event CollateralDeposited(address indexed user, address indexed collateral, uint256 amount);
    event CollateralWithdrawn(address indexed user, address indexed collateral, uint256 amount);
    event DebtMinted(address indexed user, address indexed collateral, uint256 amount);
    event DebtRepaid(address indexed user, address indexed collateral, uint256 amount);
    event Liquidation(address indexed user, address indexed collateral, uint256 collateralLiquidated, uint256 debtRepaid);
    event CollateralTypeAdded(address indexed collateral, uint256 collateralRatio, uint256 liquidationRatio);
    event CollateralTypeUpdated(address indexed collateral, uint256 collateralRatio, uint256 liquidationRatio);

    // State variables
    mapping(address => CollateralType) public collateralTypes;
    mapping(address => mapping(address => UserPosition)) public userPositions; // user => collateral => position
    
    PriceOracle public priceOracle;
    address public stablecoinAddress;
    address public treasury;
    
    uint256 public constant BASIS_POINTS = 10000;
    uint256 public liquidationPenalty = 1300; // 13% penalty in basis points
    uint256 public stabilityFeeInterval = 86400; // 1 day in seconds

    modifier validCollateral(address collateral) {
        require(collateralTypes[collateral].isActive, "CollateralManager: collateral not active");
        _;
    }

    modifier onlyStablecoin() {
        require(msg.sender == stablecoinAddress, "CollateralManager: caller is not stablecoin contract");
        _;
    }

    /**
     * @dev Constructor
     * @param _priceOracle Address of the price oracle contract
     * @param _treasury Address of the treasury contract
     */
    constructor(address _priceOracle, address _treasury) Ownable(msg.sender) {
        require(_priceOracle != address(0), "CollateralManager: invalid oracle address");
        require(_treasury != address(0), "CollateralManager: invalid treasury address");
        
        priceOracle = PriceOracle(_priceOracle);
        treasury = _treasury;
    }

    /**
     * @dev Sets the stablecoin contract address
     * @param _stablecoinAddress Address of the stablecoin contract
     */
    function setStablecoinAddress(address _stablecoinAddress) external onlyOwner {
        require(_stablecoinAddress != address(0), "CollateralManager: invalid stablecoin address");
        stablecoinAddress = _stablecoinAddress;
    }

    /**
     * @dev Adds a new collateral type
     * @param collateral Address of the collateral token
     * @param collateralRatio Minimum collateral ratio in basis points
     * @param liquidationRatio Liquidation threshold in basis points
     * @param stabilityFee Annual stability fee in basis points
     * @param debtCeiling Maximum debt allowed for this collateral type
     */
    function addCollateralType(
        address collateral,
        uint256 collateralRatio,
        uint256 liquidationRatio,
        uint256 stabilityFee,
        uint256 debtCeiling
    ) external onlyOwner {
        require(collateral != address(0), "CollateralManager: invalid collateral address");
        require(collateralRatio > liquidationRatio, "CollateralManager: collateral ratio must be higher than liquidation ratio");
        require(liquidationRatio > BASIS_POINTS, "CollateralManager: liquidation ratio must be > 100%");
        
        collateralTypes[collateral] = CollateralType({
            isActive: true,
            collateralRatio: collateralRatio,
            liquidationRatio: liquidationRatio,
            totalDeposited: 0,
            totalBorrowed: 0,
            stabilityFee: stabilityFee,
            debtCeiling: debtCeiling
        });
        
        emit CollateralTypeAdded(collateral, collateralRatio, liquidationRatio);
    }

    /**
     * @dev Deposits collateral
     * @param collateral Address of the collateral token
     * @param amount Amount to deposit
     */
    function depositCollateral(address collateral, uint256 amount) external validCollateral(collateral) nonReentrant {
        require(amount > 0, "CollateralManager: amount must be positive");
        
        UserPosition storage position = userPositions[msg.sender][collateral];
        CollateralType storage collateralType = collateralTypes[collateral];
        
        // Update stability fees before changing position
        _updateStabilityFees(msg.sender, collateral);
        
        // Transfer collateral from user
        IERC20(collateral).safeTransferFrom(msg.sender, address(this), amount);
        
        // Update balances
        position.collateralAmount += amount;
        collateralType.totalDeposited += amount;
        
        emit CollateralDeposited(msg.sender, collateral, amount);
    }

    /**
     * @dev Withdraws collateral
     * @param collateral Address of the collateral token
     * @param amount Amount to withdraw
     */
    function withdrawCollateral(address collateral, uint256 amount) external validCollateral(collateral) nonReentrant {
        require(amount > 0, "CollateralManager: amount must be positive");
        
        UserPosition storage position = userPositions[msg.sender][collateral];
        require(position.collateralAmount >= amount, "CollateralManager: insufficient collateral");
        
        // Update stability fees before changing position
        _updateStabilityFees(msg.sender, collateral);
        
        // Check if withdrawal maintains required collateral ratio
        uint256 newCollateralAmount = position.collateralAmount - amount;
        require(_isPositionSafe(msg.sender, collateral, newCollateralAmount, position.debtAmount), 
                "CollateralManager: would make position unsafe");
        
        // Update balances
        position.collateralAmount = newCollateralAmount;
        collateralTypes[collateral].totalDeposited -= amount;
        
        // Transfer collateral to user
        IERC20(collateral).safeTransfer(msg.sender, amount);
        
        emit CollateralWithdrawn(msg.sender, collateral, amount);
    }

    /**
     * @dev Mints stablecoins against collateral
     * @param collateral Address of the collateral token
     * @param amount Amount of stablecoins to mint
     */
    function mintStablecoin(address collateral, uint256 amount) external validCollateral(collateral) nonReentrant {
        require(amount > 0, "CollateralManager: amount must be positive");
        
        UserPosition storage position = userPositions[msg.sender][collateral];
        CollateralType storage collateralType = collateralTypes[collateral];
        
        // Check debt ceiling
        require(collateralType.totalBorrowed + amount <= collateralType.debtCeiling, 
                "CollateralManager: would exceed debt ceiling");
        
        // Update stability fees before changing position
        _updateStabilityFees(msg.sender, collateral);
        
        // Check if minting maintains required collateral ratio
        uint256 newDebtAmount = position.debtAmount + amount;
        require(_isPositionSafe(msg.sender, collateral, position.collateralAmount, newDebtAmount), 
                "CollateralManager: insufficient collateral");
        
        // Update balances
        position.debtAmount = newDebtAmount;
        collateralType.totalBorrowed += amount;
        
        emit DebtMinted(msg.sender, collateral, amount);
    }

    /**
     * @dev Checks if a position is safe (above collateral ratio)
     * @param user User address
     * @param collateral Collateral token address
     * @param collateralAmount Amount of collateral
     * @param debtAmount Amount of debt
     * @return True if position is safe
     */
    function _isPositionSafe(address user, address collateral, uint256 collateralAmount, uint256 debtAmount) 
        internal view returns (bool) {
        if (debtAmount == 0) return true;
        
        (uint256 collateralPrice, ) = priceOracle.getPrice(collateral);
        uint256 collateralValue = (collateralAmount * collateralPrice) / priceOracle.PRICE_PRECISION();
        uint256 requiredCollateral = (debtAmount * collateralTypes[collateral].collateralRatio) / BASIS_POINTS;
        
        return collateralValue >= requiredCollateral;
    }

    /**
     * @dev Updates stability fees for a user position
     * @param user User address
     * @param collateral Collateral token address
     */
    function _updateStabilityFees(address user, address collateral) internal {
        UserPosition storage position = userPositions[user][collateral];
        
        if (position.debtAmount == 0 || position.lastUpdate == 0) {
            position.lastUpdate = block.timestamp;
            return;
        }
        
        uint256 timeElapsed = block.timestamp - position.lastUpdate;
        uint256 stabilityFee = collateralTypes[collateral].stabilityFee;
        
        if (timeElapsed > 0 && stabilityFee > 0) {
            uint256 feeAmount = (position.debtAmount * stabilityFee * timeElapsed) / (BASIS_POINTS * 365 days);
            position.debtAmount += feeAmount;
        }
        
        position.lastUpdate = block.timestamp;
    }

    /**
     * @dev Gets the health factor of a position
     * @param user User address
     * @param collateral Collateral token address
     * @return Health factor (18 decimals)
     */
    function getHealthFactor(address user, address collateral) external view returns (uint256) {
        UserPosition memory position = userPositions[user][collateral];
        
        if (position.debtAmount == 0) return type(uint256).max;
        
        (uint256 collateralPrice, ) = priceOracle.getPrice(collateral);
        uint256 collateralValue = (position.collateralAmount * collateralPrice) / priceOracle.PRICE_PRECISION();
        
        return (collateralValue * 1e18) / position.debtAmount;
    }

    /**
     * @dev Checks if a position can be liquidated
     * @param user User address
     * @param collateral Collateral token address
     * @return True if position can be liquidated
     */
    function canLiquidate(address user, address collateral) external view returns (bool) {
        UserPosition memory position = userPositions[user][collateral];
        
        if (position.debtAmount == 0) return false;
        
        (uint256 collateralPrice, ) = priceOracle.getPrice(collateral);
        uint256 collateralValue = (position.collateralAmount * collateralPrice) / priceOracle.PRICE_PRECISION();
        uint256 liquidationThreshold = (position.debtAmount * collateralTypes[collateral].liquidationRatio) / BASIS_POINTS;
        
        return collateralValue < liquidationThreshold;
    }
}