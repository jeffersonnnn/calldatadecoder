// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title LibLoad
/// @notice Unchecked word loaders for packed byte buffers.
/// @dev Callers MUST validate bounds (see LibBounds) before using these
///      helpers. Loads may touch memory/calldata past the logical end of the
///      buffer, but any such bytes are shifted out for sizes below 32.
library LibLoad {
    /// @notice Loads the 32-byte word starting at `offset` within a memory buffer.
    function word(bytes memory data, uint256 offset) internal pure returns (bytes32 w) {
        assembly ("memory-safe") {
            w := mload(add(add(data, 0x20), offset))
        }
    }

    /// @notice Loads the 32-byte word starting at `offset` within a calldata buffer.
    function word(bytes calldata data, uint256 offset) internal pure returns (bytes32 w) {
        assembly {
            w := calldataload(add(data.offset, offset))
        }
    }

    /// @notice Loads a big-endian unsigned integer of `size` bytes (1..32)
    ///         from a memory buffer and right-aligns it.
    function uintN(bytes memory data, uint256 offset, uint256 size) internal pure returns (uint256 v) {
        assembly ("memory-safe") {
            v := shr(shl(3, sub(32, size)), mload(add(add(data, 0x20), offset)))
        }
    }

    /// @notice Loads a big-endian unsigned integer of `size` bytes (1..32)
    ///         from a calldata buffer and right-aligns it.
    function uintN(bytes calldata data, uint256 offset, uint256 size) internal pure returns (uint256 v) {
        assembly {
            v := shr(shl(3, sub(32, size)), calldataload(add(data.offset, offset)))
        }
    }
}
