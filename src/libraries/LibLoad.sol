// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title LibLoad
/// @notice Unchecked memory loads for packed byte buffers.
/// @dev These functions do NOT perform bounds checking. Callers must validate
///      offsets with LibBounds first. Reading near the end of a buffer can
///      touch adjacent memory, but the shifts discard any bytes that fall
///      outside the requested width.
library LibLoad {
    /// @notice Loads the 32-byte word starting at `offset` within `data`.
    function loadWord(bytes memory data, uint256 offset) internal pure returns (bytes32 word) {
        assembly ("memory-safe") {
            word := mload(add(add(data, 0x20), offset))
        }
    }

    /// @notice Loads a big-endian unsigned integer `width` bytes wide (1..32).
    function loadUintN(bytes memory data, uint256 offset, uint256 width) internal pure returns (uint256 value) {
        assembly ("memory-safe") {
            let word := mload(add(add(data, 0x20), offset))
            value := shr(shl(3, sub(32, width)), word)
        }
    }

    /// @notice Loads a 20-byte address at `offset`.
    function loadAddress(bytes memory data, uint256 offset) internal pure returns (address value) {
        assembly ("memory-safe") {
            value := shr(96, mload(add(add(data, 0x20), offset)))
        }
    }
}
