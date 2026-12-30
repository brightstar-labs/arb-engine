// SPDX-License-Identifier: MIT
pragma solidity ^0.8.26;

import {Script, console} from "forge-std/Script.sol";
import {ArbitrageEngine} from "../src/ArbitrageEngine.sol";

contract Deploy is Script {
    function run() external {
        uint256 pk = vm.envUint("DEPLOYER_PK");
        vm.startBroadcast(pk);
        ArbitrageEngine bot = new ArbitrageEngine();
        vm.stopBroadcast();
        console.log("ArbitrageEngine:", address(bot));
        console.log("owner:", bot.owner());
    }
}