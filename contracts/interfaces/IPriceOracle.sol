// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title IPriceOracle
 * @dev Interface for the Price Oracle contract
 */
interface IPriceOracle {
    function getPrice(address asset) external view returns (uint256 price, uint256 timestamp);
    function getPriceUnsafe(address asset) external view returns (uint256 price, uint256 timestamp);
    function updatePrice(address asset, uint256 price) external;
    function isStale(address asset) external view returns (bool);
    function getAssetValue(address asset, uint256 amount) external view returns (uint256);
    function PRICE_PRECISION() external view returns (uint256);
}