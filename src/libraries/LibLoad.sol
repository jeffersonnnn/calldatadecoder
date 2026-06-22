// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title LibLoad
/// @notice Unchecked primitive loads from a `bytes memory` buffer.
/// @dev Callers MUST validate bounds (see LibBounds) before calling these.
///      Reading a full word near the end of the buffer may touch memory past
///      the payload; the extra bytes are discarded by the shift in `loadUint`.
library LibLoad {
    /// @notice Loads the 32-byte word starting at `offset` within `data`.
    function loadWord(bytes memory data, uint256 offset) internal pure returns (bytes32 word) {
        assembly ("memory-safe") {
            word := mload(add(add(data, 0x20), offset))
        }
    }

    /// @notice Loads a big-endian unsigned integer of `size` bytes (1..32).
    /// @dev The word is right-aligned by shifting out the trailing bytes.
    function loadUint(bytes memory data, uint256 offset, uint256 size) internal pure returns (uint256 value) {
        assembly ("memory-safe") {
            value := shr(shl(3, sub(32, size)), mload(add(add(data, 0x20), offset)))
        }
    }

    /// @notice Loads a 20-byte address at `offset`.
    function loadAddress(bytes memory data, uint256 offset) internal pure returns (address addr) {
        assembly ("memory-safe") {
            addr := shr(96, mload(add(add(data, 0x20), offset)))
        }
    }
}
