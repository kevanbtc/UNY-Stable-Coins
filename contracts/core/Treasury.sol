// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title Treasury
 * @dev Manages protocol treasury and reserves
 * @notice This contract handles treasury operations, reserve management, and protocol fees
 */
contract Treasury is Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;

    // Events
    event FundsDeposited(address indexed token, uint256 amount, address indexed depositor);
    event FundsWithdrawn(address indexed token, uint256 amount, address indexed recipient);
    event ReserveAllocation(address indexed token, uint256 amount, string purpose);
    event EmergencyWithdrawal(address indexed token, uint256 amount, address indexed recipient);

    // State variables
    mapping(address => uint256) public reserves; // token => amount
    mapping(address => bool) public authorizedTokens;
    mapping(address => bool) public treasuryManagers;
    
    uint256 public emergencyWithdrawalDelay = 7 days;
    mapping(address => uint256) public emergencyWithdrawalRequests; // token => timestamp

    modifier onlyTreasuryManager() {
        require(treasuryManagers[msg.sender], "Treasury: not authorized manager");
        _;
    }

    modifier validToken(address token) {
        require(authorizedTokens[token], "Treasury: token not authorized");
        _;
    }

    /**
     * @dev Constructor
     */
    constructor() Ownable(msg.sender) {
        treasuryManagers[msg.sender] = true;
    }

    /**
     * @dev Adds an authorized token
     * @param token Token address to authorize
     */
    function addAuthorizedToken(address token) external onlyOwner {
        require(token != address(0), "Treasury: invalid token address");
        authorizedTokens[token] = true;
    }

    /**
     * @dev Removes an authorized token
     * @param token Token address to remove
     */
    function removeAuthorizedToken(address token) external onlyOwner {
        authorizedTokens[token] = false;
    }

    /**
     * @dev Adds a treasury manager
     * @param manager Address to add as manager
     */
    function addTreasuryManager(address manager) external onlyOwner {
        require(manager != address(0), "Treasury: invalid manager address");
        treasuryManagers[manager] = true;
    }

    /**
     * @dev Removes a treasury manager
     * @param manager Address to remove as manager
     */
    function removeTreasuryManager(address manager) external onlyOwner {
        treasuryManagers[manager] = false;
    }

    /**
     * @dev Deposits funds to the treasury
     * @param token Token address
     * @param amount Amount to deposit
     */
    function deposit(address token, uint256 amount) external validToken(token) nonReentrant {
        require(amount > 0, "Treasury: amount must be positive");
        
        IERC20(token).safeTransferFrom(msg.sender, address(this), amount);
        reserves[token] += amount;
        
        emit FundsDeposited(token, amount, msg.sender);
    }

    /**
     * @dev Withdraws funds from the treasury
     * @param token Token address
     * @param amount Amount to withdraw
     * @param recipient Recipient address
     */
    function withdraw(address token, uint256 amount, address recipient) 
        external 
        onlyTreasuryManager 
        validToken(token) 
        nonReentrant 
    {
        require(amount > 0, "Treasury: amount must be positive");
        require(recipient != address(0), "Treasury: invalid recipient");
        require(reserves[token] >= amount, "Treasury: insufficient reserves");
        
        reserves[token] -= amount;
        IERC20(token).safeTransfer(recipient, amount);
        
        emit FundsWithdrawn(token, amount, recipient);
    }

    /**
     * @dev Allocates reserves for specific purposes
     * @param token Token address
     * @param amount Amount to allocate
     * @param purpose Purpose of the allocation
     */
    function allocateReserves(address token, uint256 amount, string memory purpose) 
        external 
        onlyTreasuryManager 
        validToken(token) 
    {
        require(amount > 0, "Treasury: amount must be positive");
        require(reserves[token] >= amount, "Treasury: insufficient reserves");
        require(bytes(purpose).length > 0, "Treasury: purpose required");
        
        // This would typically involve moving funds to a specific contract or purpose
        emit ReserveAllocation(token, amount, purpose);
    }

    /**
     * @dev Initiates emergency withdrawal request
     * @param token Token address
     */
    function requestEmergencyWithdrawal(address token) external onlyOwner {
        emergencyWithdrawalRequests[token] = block.timestamp;
    }

    /**
     * @dev Executes emergency withdrawal after delay
     * @param token Token address
     * @param amount Amount to withdraw
     * @param recipient Emergency recipient
     */
    function executeEmergencyWithdrawal(address token, uint256 amount, address recipient) 
        external 
        onlyOwner 
        nonReentrant 
    {
        require(recipient != address(0), "Treasury: invalid recipient");
        require(emergencyWithdrawalRequests[token] != 0, "Treasury: no emergency request");
        require(
            block.timestamp >= emergencyWithdrawalRequests[token] + emergencyWithdrawalDelay,
            "Treasury: emergency delay not met"
        );
        require(amount <= IERC20(token).balanceOf(address(this)), "Treasury: insufficient balance");
        
        delete emergencyWithdrawalRequests[token];
        IERC20(token).safeTransfer(recipient, amount);
        
        emit EmergencyWithdrawal(token, amount, recipient);
    }

    /**
     * @dev Gets reserve balance for a token
     * @param token Token address
     * @return Reserve balance
     */
    function getReserves(address token) external view returns (uint256) {
        return reserves[token];
    }

    /**
     * @dev Gets actual token balance
     * @param token Token address
     * @return Actual token balance
     */
    function getBalance(address token) external view returns (uint256) {
        return IERC20(token).balanceOf(address(this));
    }

    /**
     * @dev Updates emergency withdrawal delay
     * @param _delay New delay in seconds
     */
    function updateEmergencyDelay(uint256 _delay) external onlyOwner {
        require(_delay > 0, "Treasury: invalid delay");
        emergencyWithdrawalDelay = _delay;
    }
}