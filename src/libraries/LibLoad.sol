// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title LibLoad
/// @notice Raw, unchecked memory loads from packed byte arrays.
/// @dev Callers MUST validate bounds beforehand (see LibBounds). Reading the
///      final bytes of a buffer may pull in trailing memory past `data.length`;
///      the shift in `loadRightAligned` discards those bytes.
library LibLoad {
    /// @notice Loads 32 bytes starting at `offset` within `data`'s payload.
    function loadWord(bytes memory data, uint256 offset) internal pure returns (bytes32 word) {
        assembly ("memory-safe") {
            word := mload(add(add(data, 0x20), offset))
        }
    }

    /// @notice Loads `size` bytes (1..32) at `offset` and right-aligns them into a uint256.
    function loadRightAligned(bytes memory data, uint256 offset, uint256 size) internal pure returns (uint256 value) {
        assembly ("memory-safe") {
            value := shr(sub(256, shl(3, size)), mload(add(add(data, 0x20), offset)))
        }
    }

    /// @notice Copies `size` bytes starting at `offset` into a freshly allocated array.
    function slice(bytes memory data, uint256 offset, uint256 size) internal pure returns (bytes memory out) {
        out = new bytes(size);
        assembly ("memory-safe") {
            let src := add(add(data, 0x20), offset)
            let dst := add(out, 0x20)
            for { let i := 0 } lt(i, size) { i := add(i, 0x20) } {
                mstore(add(dst, i), mload(add(src, i)))
            }
            // Zero any bytes copied past `size` in the last word.
            mstore(add(dst, size), 0)
        }
    }
}
