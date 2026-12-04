// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {IAccessControl} from "@openzeppelin/contracts/access/IAccessControl.sol";
import {AnchorRegistry} from "../src/AnchorRegistry.sol";

contract AnchorRegistryTest is Test {
    AnchorRegistry internal registry;
    address internal admin = makeAddr("admin");
    address internal anchorer = makeAddr("anchorer");

    function setUp() public {
        registry = new AnchorRegistry(admin, anchorer);
    }

    // 정렬된 쌍 해시(OpenZeppelin MerkleProof와 같은 규칙)
    function _hashPair(bytes32 a, bytes32 b) internal pure returns (bytes32) {
        return a < b ? keccak256(abi.encode(a, b)) : keccak256(abi.encode(b, a));
    }

    function _fourLeafTree(bytes32[4] memory leaves) internal pure returns (bytes32 root, bytes32 n01, bytes32 n23) {
        n01 = _hashPair(leaves[0], leaves[1]);
        n23 = _hashPair(leaves[2], leaves[3]);
        root = _hashPair(n01, n23);
    }

    function test_anchor_recordsBatch() public {
        vm.warp(1_800_000_000);
        vm.prank(anchorer);
        uint256 id = registry.anchor(keccak256("root"), 10);

        assertEq(id, 1);
        assertEq(registry.batchCount(), 1);
        assertEq(registry.batchIdOf(keccak256("root")), 1);
        AnchorRegistry.Batch memory b = registry.getBatch(1);
        assertEq(b.root, keccak256("root"));
        assertEq(b.leafCount, 10);
        assertEq(b.anchoredAt, 1_800_000_000);
    }

    function test_anchor_emitsEvent() public {
        vm.expectEmit(true, true, false, true, address(registry));
        emit AnchorRegistry.Anchored(1, keccak256("root"), 3, uint64(block.timestamp));
        vm.prank(anchorer);
        registry.anchor(keccak256("root"), 3);
    }

    function test_anchor_revertsForNonAnchorer() public {
        address stranger = makeAddr("stranger");
        vm.expectRevert(
            abi.encodeWithSelector(
                IAccessControl.AccessControlUnauthorizedAccount.selector, stranger, registry.ANCHORER_ROLE()
            )
        );
        vm.prank(stranger);
        registry.anchor(keccak256("root"), 1);
    }

    function test_anchor_revertsOnDuplicateRoot() public {
        vm.startPrank(anchorer);
        registry.anchor(keccak256("root"), 1);
        vm.expectRevert(abi.encodeWithSelector(AnchorRegistry.AlreadyAnchored.selector, keccak256("root"), 1));
        registry.anchor(keccak256("root"), 1);
        vm.stopPrank();
    }

    function test_anchor_revertsOnEmptyInput() public {
        vm.startPrank(anchorer);
        vm.expectRevert(AnchorRegistry.EmptyRoot.selector);
        registry.anchor(bytes32(0), 1);
        vm.expectRevert(AnchorRegistry.EmptyBatch.selector);
        registry.anchor(keccak256("root"), 0);
        vm.stopPrank();
    }

    function test_getBatch_revertsForUnknownId() public {
        vm.expectRevert(abi.encodeWithSelector(AnchorRegistry.UnknownBatch.selector, 0));
        registry.getBatch(0);
        vm.expectRevert(abi.encodeWithSelector(AnchorRegistry.UnknownBatch.selector, 1));
        registry.getBatch(1);
    }

    function testFuzz_verify_fourLeafTree(bytes32[4] memory contentHashes, bytes32[4] memory salts, uint8 pick) public {
        bytes32[4] memory leaves;
        for (uint256 j; j < 4; ++j) {
            leaves[j] = registry.leafOf(contentHashes[j], salts[j]);
        }
        (bytes32 root, bytes32 n01, bytes32 n23) = _fourLeafTree(leaves);
        vm.assume(root != bytes32(0));

        vm.warp(1_800_000_000);
        vm.prank(anchorer);
        uint256 id = registry.anchor(root, 4);

        uint256 i = pick % 4;
        bytes32[] memory proof = new bytes32[](2);
        proof[0] = leaves[i ^ 1]; // 형제 잎
        proof[1] = i < 2 ? n23 : n01; // 삼촌 노드

        _assertIncluded(id, contentHashes[i], salts[i], proof);
        // 솔트가 다르면(=파기된 레코드를 추측하려는 경우) 검증되지 않는다.
        _assertNotIncluded(id, contentHashes[i], ~salts[i], proof);
    }

    function _assertIncluded(uint256 id, bytes32 contentHash, bytes32 salt, bytes32[] memory proof) internal view {
        (bool ok, uint64 at) = registry.verify(id, contentHash, salt, proof);
        assertTrue(ok);
        assertEq(at, 1_800_000_000);
    }

    function _assertNotIncluded(uint256 id, bytes32 contentHash, bytes32 salt, bytes32[] memory proof) internal view {
        (bool ok, uint64 at) = registry.verify(id, contentHash, salt, proof);
        assertFalse(ok);
        assertEq(at, 0);
    }
}
