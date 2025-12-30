// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {OutOfBounds, CursorOverflow} from "../errors/DecoderErrors.sol";

/// @title LibBounds
/// @notice Bounds-checking helpers used by the packed reader and schema validator.
/// @dev Earlier versions computed `offset + size` inside an `unchecked` block and
///      compared the sum against `length`. A huge `offset` (or `size`) could wrap
///      the sum to a small value and slip past the check, so a malicious cursor
///      could read outside the payload. All checks are now phrased so that no
///      intermediate arithmetic can overflow.
library LibBounds {
    /// @notice Reverts unless the range [offset, offset + size) lies within `length` bytes.
    /// @param length Total length of the underlying buffer.
    /// @param offset Start position of the read.
    /// @param size Number of bytes to read.
    function check(uint256 length, uint256 offset, uint256 size) internal pure {
        // `offset <= length` guarantees `length - offset` cannot underflow,
        // and comparing `size` against the remainder avoids computing a sum.
        if (offset > length || size > length - offset) {
            revert OutOfBounds(offset, size, length);
        }
    }

    /// @notice Returns true if the range [offset, offset + size) lies within `length` bytes.
    function inBounds(uint256 length, uint256 offset, uint256 size) internal pure returns (bool) {
        return offset <= length && size <= length - offset;
    }

    /// @notice Returns the number of bytes remaining after `offset`, or zero if past the end.
    function remaining(uint256 length, uint256 offset) internal pure returns (uint256) {
        unchecked {
            // Safe: subtraction only performed when offset < length.
            return offset < length ? length - offset : 0;
        }
    }

    /// @notice Advances a cursor by `size` bytes, reverting if the result would overflow.
    /// @dev Callers must still run `check` against the buffer length; this only
    ///      guards the cursor arithmetic itself.
    function advance(uint256 offset, uint256 size) internal pure returns (uint256 next) {
        unchecked {
            next = offset + size;
        }
        if (next < offset) revert CursorOverflow(offset, size);
    }
}
