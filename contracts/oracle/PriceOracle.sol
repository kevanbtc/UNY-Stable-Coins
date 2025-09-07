// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title PriceOracle
 * @dev Aggregates price feeds from multiple sources for the stablecoin system
 * @notice This contract provides price data for collateral assets and stablecoin valuation
 */
contract PriceOracle is Ownable, ReentrancyGuard {
    struct PriceFeed {
        uint256 price;
        uint256 timestamp;
        bool isActive;
        address feedAddress;
    }

    // Events
    event PriceUpdated(address indexed asset, uint256 price, uint256 timestamp);
    event FeedAdded(address indexed asset, address indexed feedAddress);
    event FeedRemoved(address indexed asset);
    event FeedStatusChanged(address indexed asset, bool isActive);

    // State variables
    mapping(address => PriceFeed) public priceFeeds;
    mapping(address => bool) public priceUpdaters;
    
    uint256 public constant PRICE_PRECISION = 1e8; // 8 decimal places
    uint256 public staleThreshold = 3600; // 1 hour in seconds
    
    modifier onlyPriceUpdater() {
        require(priceUpdaters[msg.sender], "PriceOracle: caller is not a price updater");
        _;
    }

    modifier validAsset(address asset) {
        require(asset != address(0), "PriceOracle: invalid asset address");
        require(priceFeeds[asset].isActive, "PriceOracle: asset feed not active");
        _;
    }

    /**
     * @dev Constructor that sets up the initial owner
     */
    constructor() Ownable(msg.sender) {
        priceUpdaters[msg.sender] = true;
    }

    /**
     * @dev Adds a new price feed for an asset
     * @param asset The address of the asset
     * @param feedAddress The address of the price feed contract
     */
    function addPriceFeed(address asset, address feedAddress) external onlyOwner {
        require(asset != address(0), "PriceOracle: invalid asset address");
        require(feedAddress != address(0), "PriceOracle: invalid feed address");
        
        priceFeeds[asset] = PriceFeed({
            price: 0,
            timestamp: 0,
            isActive: true,
            feedAddress: feedAddress
        });
        
        emit FeedAdded(asset, feedAddress);
    }

    /**
     * @dev Removes a price feed for an asset
     * @param asset The address of the asset
     */
    function removePriceFeed(address asset) external onlyOwner {
        require(asset != address(0), "PriceOracle: invalid asset address");
        
        delete priceFeeds[asset];
        emit FeedRemoved(asset);
    }

    /**
     * @dev Updates the price for an asset
     * @param asset The address of the asset
     * @param price The new price (with PRICE_PRECISION decimals)
     */
    function updatePrice(address asset, uint256 price) external onlyPriceUpdater nonReentrant {
        require(asset != address(0), "PriceOracle: invalid asset address");
        require(price > 0, "PriceOracle: price must be positive");
        require(priceFeeds[asset].isActive, "PriceOracle: asset feed not active");
        
        priceFeeds[asset].price = price;
        priceFeeds[asset].timestamp = block.timestamp;
        
        emit PriceUpdated(asset, price, block.timestamp);
    }

    /**
     * @dev Gets the latest price for an asset
     * @param asset The address of the asset
     * @return price The latest price
     * @return timestamp The timestamp of the price update
     */
    function getPrice(address asset) external view validAsset(asset) returns (uint256 price, uint256 timestamp) {
        PriceFeed memory feed = priceFeeds[asset];
        require(feed.price > 0, "PriceOracle: no price available");
        require(!isStale(asset), "PriceOracle: price is stale");
        
        return (feed.price, feed.timestamp);
    }

    /**
     * @dev Gets the latest price for an asset without staleness check
     * @param asset The address of the asset
     * @return price The latest price
     * @return timestamp The timestamp of the price update
     */
    function getPriceUnsafe(address asset) external view validAsset(asset) returns (uint256 price, uint256 timestamp) {
        PriceFeed memory feed = priceFeeds[asset];
        return (feed.price, feed.timestamp);
    }

    /**
     * @dev Checks if a price feed is stale
     * @param asset The address of the asset
     * @return True if the price is stale, false otherwise
     */
    function isStale(address asset) public view returns (bool) {
        PriceFeed memory feed = priceFeeds[asset];
        if (feed.timestamp == 0) return true;
        return block.timestamp - feed.timestamp > staleThreshold;
    }

    /**
     * @dev Sets the stale threshold for price feeds
     * @param _staleThreshold New stale threshold in seconds
     */
    function setStaleThreshold(uint256 _staleThreshold) external onlyOwner {
        require(_staleThreshold > 0, "PriceOracle: threshold must be positive");
        staleThreshold = _staleThreshold;
    }

    /**
     * @dev Activates or deactivates a price feed
     * @param asset The address of the asset
     * @param isActive New active status
     */
    function setFeedStatus(address asset, bool isActive) external onlyOwner {
        require(asset != address(0), "PriceOracle: invalid asset address");
        
        priceFeeds[asset].isActive = isActive;
        emit FeedStatusChanged(asset, isActive);
    }

    /**
     * @dev Adds a price updater
     * @param updater The address to add as price updater
     */
    function addPriceUpdater(address updater) external onlyOwner {
        require(updater != address(0), "PriceOracle: invalid updater address");
        priceUpdaters[updater] = true;
    }

    /**
     * @dev Removes a price updater
     * @param updater The address to remove as price updater
     */
    function removePriceUpdater(address updater) external onlyOwner {
        priceUpdaters[updater] = false;
    }

    /**
     * @dev Gets the feed information for an asset
     * @param asset The address of the asset
     * @return The complete price feed struct
     */
    function getFeedInfo(address asset) external view returns (PriceFeed memory) {
        return priceFeeds[asset];
    }

    /**
     * @dev Calculates the USD value of an asset amount
     * @param asset The address of the asset
     * @param amount The amount of the asset
     * @return The USD value with PRICE_PRECISION decimals
     */
    function getAssetValue(address asset, uint256 amount) external view validAsset(asset) returns (uint256) {
        (uint256 price, ) = this.getPrice(asset);
        return (amount * price) / PRICE_PRECISION;
    }
}