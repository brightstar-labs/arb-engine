// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Test} from "forge-std/Test.sol";
import {ArbitrageEngine} from "../src/ArbitrageEngine.sol";

interface IERC20 {
    function balanceOf(address) external view returns (uint256);
}

contract ForkTest is Test {
    address alice = address(0xA11CE);
    address constant USDC = 0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48;

    receive() external payable {}

    function testFork_SwapLegProducesUSDC() public {
        vm.createSelectFork("mainnet");
        ArbitrageEngine bot = new ArbitrageEngine();
        vm.deal(alice, 10 ether);

        vm.prank(alice);
        bot.start{value: 1 ether}();

        uint256 usdc = IERC20(USDC).balanceOf(address(bot));
        emit log_named_uint("usdc received", usdc);
        emit log_named_uint("eth remaining", address(bot).balance);

        assertGt(usdc, 0, "no USDC from leg");
        assertGt(address(bot).balance, 0.99 ether);
        assertLt(address(bot).balance, 1 ether);
    }
}