// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {Script, console} from "forge-std/Script.sol";
import {AnchorRegistry} from "../src/AnchorRegistry.sol";

/// 사용 예(로컬 anvil):
///   ADMIN=0x... ANCHORER=0x... forge script script/DeployAnchorRegistry.s.sol \
///     --rpc-url http://127.0.0.1:8545 --broadcast --private-key <anvil 개발용 키>
/// 운영망 배포에서는 ADMIN을 Safe 멀티시그 주소로 둔다(research/06 §6).
contract DeployAnchorRegistry is Script {
    function run() external returns (AnchorRegistry registry) {
        address admin = vm.envAddress("ADMIN");
        address anchorer = vm.envAddress("ANCHORER");
        vm.startBroadcast();
        registry = new AnchorRegistry(admin, anchorer);
        vm.stopBroadcast();
        console.log("AnchorRegistry", address(registry));
    }
}
