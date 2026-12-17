// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

/**
 * TestUSD
 * A pretend dollar for testing. 1 token = $1 of fake money.
 * It has no real value. Anyone can get free tokens from the faucet.
 */
contract TestUSD is ERC20 {

    constructor() ERC20("Test USD", "TUSD") {}

    // Gives whoever calls it 1,000 free TestUSD.
    // The caller pays the gas fee, like any other action that changes data.
    function faucet() external {
        _mint(msg.sender, 1000 * 10 ** decimals());
    }
}