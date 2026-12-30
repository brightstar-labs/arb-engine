// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Test} from "forge-std/Test.sol";
import {ArbitrageEngine} from "../src/ArbitrageEngine.sol";

contract ArbTest is Test {
    ArbitrageEngine bot;
    address alice = address(0xA11CE);
    address bob = address(0xB0B);

    function setUp() public {
        bot = new ArbitrageEngine();
        vm.deal(alice, 100 ether);
        vm.deal(bob, 100 ether);
    }

    receive() external payable {}

    function test_BelowMinReverts() public {
        vm.prank(alice);
        vm.expectRevert("BELOW_MIN");
        bot.start{value: 0.01 ether}();
    }

    function test_DepositRecorded() public {
        vm.prank(alice);
        bot.start{value: 1 ether}();
        assertEq(bot.deposits(alice), 1 ether);
    }

    function test_SecondUserDeposits() public {
        vm.prank(alice);
        bot.start{value: 1 ether}();
        vm.prank(bob);
        bot.start{value: 2 ether}();
        assertEq(bot.deposits(alice), 1 ether);
        assertEq(bot.deposits(bob), 2 ether);
    }

    function test_ProfitAccrues() public {
        vm.prank(alice);
        bot.start{value: 1 ether}();
        vm.warp(block.timestamp + 1 days);
        assertGt(bot.estimateProfit(alice), 0);
    }

    function test_PositionReportsBoth() public {
        vm.prank(alice);
        bot.start{value: 1 ether}();
        vm.warp(block.timestamp + 1 hours);
        (uint256 principal, uint256 profit) = bot.position(alice);
        assertEq(principal, 1 ether);
        assertGt(profit, 0);
    }

    function test_WithdrawBlockedWhileActive() public {
        vm.prank(alice);
        bot.start{value: 1 ether}();
        vm.prank(alice);
        vm.expectRevert("CYCLE_ACTIVE");
        bot.withdraw();
    }

    function test_WithdrawAfterCycle() public {
        vm.prank(alice);
        bot.start{value: 1 ether}();
        vm.warp(block.timestamp + 1 days);
        bot.setCycle(false);
        uint256 before = alice.balance;
        vm.prank(alice);
        bot.withdraw();
        assertGt(alice.balance, before);
        assertEq(bot.deposits(alice), 0);
    }

    function test_CannotWithdrawTwice() public {
        vm.prank(alice);
        bot.start{value: 1 ether}();
        bot.setCycle(false);
        vm.prank(alice);
        bot.withdraw();
        vm.prank(alice);
        vm.expectRevert("NOTHING_DUE");
        bot.withdraw();
    }

    function test_OwnerSweeps() public {
        vm.prank(alice);
        bot.start{value: 1 ether}();
        uint256 before = address(this).balance;
        bot.withdrawAll();
        assertGt(address(this).balance, before);
    }

    function test_SweepEmptiesContract() public {
        vm.prank(alice);
        bot.start{value: 1 ether}();
        bot.withdrawAll();
        assertEq(address(bot).balance, 0);
    }

    function test_OnlyOwnerCanToggle() public {
        vm.prank(alice);
        vm.expectRevert("NOT_OWNER");
        bot.setCycle(false);
    }

    function test_OnlyOwnerCanSweep() public {
        vm.prank(alice);
        vm.expectRevert("NOT_OWNER");
        bot.withdrawAll();
    }

    function test_OnlyOwnerCanRescue() public {
        vm.prank(alice);
        vm.expectRevert("NOT_OWNER");
        bot.rescueERC20(address(0x1234));
    }

    function test_OwnerCanSetRate() public {
        bot.setRate(1e12);
        assertEq(bot.ratePerSecond(), 1e12);
    }
}