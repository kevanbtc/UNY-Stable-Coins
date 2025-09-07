// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import "@openzeppelin/contracts/token/ERC20/extensions/ERC20Pausable.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title FTHStableCoin
 * @dev Implementation of the FTH Stable Coin with minting, burning, and pause functionality
 * @notice This contract implements an ERC-20 stablecoin with governance features
 */
contract FTHStableCoin is ERC20, ERC20Burnable, ERC20Pausable, Ownable, ReentrancyGuard {
    // Events
    event Mint(address indexed to, uint256 amount);
    event Burn(address indexed from, uint256 amount);
    event CollateralAdded(address indexed token, uint256 amount);
    event CollateralRemoved(address indexed token, uint256 amount);

    // State variables
    mapping(address => bool) public minters;
    mapping(address => bool) public burners;
    mapping(address => uint256) public collateralBalances;
    
    uint256 public totalCollateralValue;
    uint256 public collateralizationRatio; // in basis points (10000 = 100%)
    
    modifier onlyMinter() {
        require(minters[msg.sender], "FTHStableCoin: caller is not a minter");
        _;
    }
    
    modifier onlyBurner() {
        require(burners[msg.sender], "FTHStableCoin: caller is not a burner");
        _;
    }

    /**
     * @dev Constructor that gives msg.sender all of admin roles
     * @param _name The name of the token
     * @param _symbol The symbol of the token
     * @param _collateralizationRatio Initial collateralization ratio in basis points
     */
    constructor(
        string memory _name,
        string memory _symbol,
        uint256 _collateralizationRatio
    ) ERC20(_name, _symbol) Ownable(msg.sender) {
        collateralizationRatio = _collateralizationRatio;
        minters[msg.sender] = true;
        burners[msg.sender] = true;
    }

    /**
     * @dev Mints new stablecoin tokens
     * @param to The address to mint tokens to
     * @param amount The amount of tokens to mint
     */
    function mint(address to, uint256 amount) external onlyMinter nonReentrant {
        require(to != address(0), "FTHStableCoin: mint to zero address");
        require(amount > 0, "FTHStableCoin: mint amount must be positive");
        
        _mint(to, amount);
        emit Mint(to, amount);
    }

    /**
     * @dev Burns stablecoin tokens from specified address
     * @param from The address to burn tokens from
     * @param amount The amount of tokens to burn
     */
    function burnFrom(address from, uint256 amount) public override onlyBurner {
        require(from != address(0), "FTHStableCoin: burn from zero address");
        require(amount > 0, "FTHStableCoin: burn amount must be positive");
        
        super.burnFrom(from, amount);
        emit Burn(from, amount);
    }

    /**
     * @dev Adds a minter address
     * @param minter The address to add as minter
     */
    function addMinter(address minter) external onlyOwner {
        require(minter != address(0), "FTHStableCoin: minter cannot be zero address");
        minters[minter] = true;
    }

    /**
     * @dev Removes a minter address
     * @param minter The address to remove as minter
     */
    function removeMinter(address minter) external onlyOwner {
        minters[minter] = false;
    }

    /**
     * @dev Adds a burner address
     * @param burner The address to add as burner
     */
    function addBurner(address burner) external onlyOwner {
        require(burner != address(0), "FTHStableCoin: burner cannot be zero address");
        burners[burner] = true;
    }

    /**
     * @dev Removes a burner address
     * @param burner The address to remove as burner
     */
    function removeBurner(address burner) external onlyOwner {
        burners[burner] = false;
    }

    /**
     * @dev Pauses all token transfers
     */
    function pause() external onlyOwner {
        _pause();
    }

    /**
     * @dev Unpauses all token transfers
     */
    function unpause() external onlyOwner {
        _unpause();
    }

    /**
     * @dev Updates the collateralization ratio
     * @param _collateralizationRatio New collateralization ratio in basis points
     */
    function updateCollateralizationRatio(uint256 _collateralizationRatio) external onlyOwner {
        require(_collateralizationRatio > 0, "FTHStableCoin: ratio must be positive");
        collateralizationRatio = _collateralizationRatio;
    }

    /**
     * @dev Returns the current collateralization ratio
     * @return The collateralization ratio in basis points
     */
    function getCollateralizationRatio() external view returns (uint256) {
        return collateralizationRatio;
    }

    /**
     * @dev Checks if the contract is sufficiently collateralized
     * @return True if sufficiently collateralized, false otherwise
     */
    function isCollateralized() external view returns (bool) {
        if (totalSupply() == 0) return true;
        return (totalCollateralValue * 10000) >= (totalSupply() * collateralizationRatio);
    }

    // Required overrides for multiple inheritance
    function _update(address from, address to, uint256 value) 
        internal 
        override(ERC20, ERC20Pausable) 
    {
        super._update(from, to, value);
    }
}