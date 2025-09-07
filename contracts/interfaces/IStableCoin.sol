// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title IStableCoin
 * @dev Interface for the FTH StableCoin contract
 */
interface IStableCoin {
    function mint(address to, uint256 amount) external;
    function burnFrom(address from, uint256 amount) external;
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
    function allowance(address owner, address spender) external view returns (uint256);
    function pause() external;
    function unpause() external;
    function paused() external view returns (bool);
}