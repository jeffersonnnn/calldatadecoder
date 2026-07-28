// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {OutOfBounds} from "../errors/DecoderErrors.sol";

/// @title LibBounds
/// @notice Minimal helpers for validating cursor reads against a buffer length.
/// @dev All functions are `internal pure` so they inline into callers. Overflow
///      of `offset + size` is treated as an out-of-bounds read rather than
///      a panic, so callers always receive a descriptive custom error.
library LibBounds {
    /// @notice Reverts unless `size` bytes starting at `offset` fit in `length`.
    /// @param offset Starting byte offset of the read.
    /// @param size   Number of bytes to read.
    /// @param length Total length of the buffer being read.
    function check(uint256 offset, uint256 size, uint256 length) internal pure {
        // `offset <= length` guarantees `length - offset` cannot underflow,
        // and comparing against the remainder avoids computing `offset + size`.
        if (offset > length || size > length - offset) {
            revert OutOfBounds(offset, size, length);
        }
    }

    /// @notice Validates a read and returns the offset immediately after it.
    /// @param offset Starting byte offset of the read.
    /// @param size   Number of bytes to read.
    /// @param length Total length of the buffer being read.
    /// @return next  The cursor position after consuming `size` bytes.
    function advance(uint256 offset, uint256 size, uint256 length) internal pure returns (uint256 next) {
        check(offset, size, length);
        // Safe: `check` proved `offset + size <= length`.
        unchecked {
            next = offset + size;
        }
    }

    /// @notice Number of unread bytes between `offset` and `length`.
    /// @dev Returns zero instead of reverting when the cursor is past the end.
    /// @param offset Current cursor position.
    /// @param length Total length of the buffer.
    /// @return The count of bytes still available to read.
    function remaining(uint256 offset, uint256 length) internal pure returns (uint256) {
        unchecked {
            return offset >= length ? 0 : length - offset;
        }
    }

    /// @notice Whether `size` more bytes can be read from `offset`.
    /// @param offset Current cursor position.
    /// @param size   Number of bytes the caller intends to read.
    /// @param length Total length of the buffer.
    /// @return True when the read would be in bounds.
    function fits(uint256 offset, uint256 size, uint256 length) internal pure returns (bool) {
        return offset <= length && size <= length - offset;
    }
}
