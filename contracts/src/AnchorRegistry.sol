// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.24;

import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {MerkleProof} from "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";

/// @title AnchorRegistry
/// @notice 오프체인에서 모은 원본 해시 배치의 머클 루트를 기록한다(docs/architecture.md, ADR 0001).
/// @dev 잎(leaf) 형식: keccak256(bytes.concat(keccak256(abi.encode(contentHash, salt))))
///      - contentHash: 원본 파일의 SHA-256
///      - salt: 레코드별 랜덤 32바이트. 오프체인에만 보관하며, 지우면 해당 레코드를 파기한 것으로 본다.
///      OpenZeppelin StandardMerkleTree(정렬된 쌍 해시)와 같은 방식이다.
///      체인에는 개인정보를 기록하지 않는다. 루트, 건수, 시각만 남는다.
contract AnchorRegistry is AccessControl {
    bytes32 public constant ANCHORER_ROLE = keccak256("ANCHORER_ROLE");

    struct Batch {
        bytes32 root;
        uint64 leafCount;
        uint64 anchoredAt;
    }

    /// @dev batchId는 1부터 시작한다. 0은 "없음"을 뜻한다.
    Batch[] private _batches;
    mapping(bytes32 root => uint256 batchId) public batchIdOf;

    event Anchored(uint256 indexed batchId, bytes32 indexed root, uint64 leafCount, uint64 anchoredAt);

    error EmptyRoot();
    error EmptyBatch();
    error AlreadyAnchored(bytes32 root, uint256 batchId);
    error UnknownBatch(uint256 batchId);

    constructor(address admin, address anchorer) {
        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(ANCHORER_ROLE, anchorer);
    }

    /// @notice 배치 머클 루트를 기록한다. 같은 루트는 두 번 기록할 수 없다.
    function anchor(bytes32 root, uint64 leafCount) external onlyRole(ANCHORER_ROLE) returns (uint256 batchId) {
        if (root == bytes32(0)) revert EmptyRoot();
        if (leafCount == 0) revert EmptyBatch();
        uint256 existing = batchIdOf[root];
        if (existing != 0) revert AlreadyAnchored(root, existing);

        // casting to 'uint64' is safe because block.timestamp (seconds) stays below 2^64 for ~5.8e11 years
        // forge-lint: disable-next-line(unsafe-typecast)
        uint64 ts = uint64(block.timestamp);
        _batches.push(Batch({root: root, leafCount: leafCount, anchoredAt: ts}));
        batchId = _batches.length;
        batchIdOf[root] = batchId;
        emit Anchored(batchId, root, leafCount, ts);
    }

    function batchCount() external view returns (uint256) {
        return _batches.length;
    }

    function getBatch(uint256 batchId) public view returns (Batch memory) {
        // Batch에 anchoredAt이 들어 있어 Slither가 오탐한다. 이 비교는 배치 번호 범위만 확인한다.
        // slither-disable-next-line timestamp
        if (batchId == 0 || batchId > _batches.length) revert UnknownBatch(batchId);
        return _batches[batchId - 1];
    }

    /// @notice 레코드의 잎 값을 계산한다. 오프체인 구현과 맞추기 위한 기준 함수다.
    function leafOf(bytes32 contentHash, bytes32 salt) public pure returns (bytes32) {
        return keccak256(bytes.concat(keccak256(abi.encode(contentHash, salt))));
    }

    /// @notice 원본이 해당 배치에 포함되어 있는지 검증하고, 기록 시각을 돌려준다.
    /// @return included 포함 여부
    /// @return anchoredAt 배치가 기록된 블록 시각(포함되지 않으면 0)
    function verify(uint256 batchId, bytes32 contentHash, bytes32 salt, bytes32[] calldata proof)
        external
        view
        returns (bool included, uint64 anchoredAt)
    {
        Batch memory b = getBatch(batchId);
        included = MerkleProof.verifyCalldata(proof, b.root, leafOf(contentHash, salt));
        anchoredAt = included ? b.anchoredAt : 0;
    }
}
