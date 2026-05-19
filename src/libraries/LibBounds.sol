// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title LibBounds
/// @notice Overflow-safe bounds checks for reading fixed-size fields out of packed byte buffers.
/// @dev Earlier versions computed `offset + size` inside an `unchecked` block and compared the sum
///      against `length`. A sufficiently large `offset` (e.g. one supplied by a malicious schema or
///      a fuzzed cursor) could wrap the sum to a small value and pass the check, letting callers
///      read past the end of the buffer. All checks are now expressed as `offset > length - size`,
///      guarded by `size <= length`. Neither expression can overflow or underflow.
library LibBounds {
    /// @notice Thrown when a read of `size` bytes at `offset` does not fit inside a buffer of `length` bytes.
    error OutOfBounds(uint256 offset, uint256 size, uint256 length);

    /// @notice Thrown when a payload's total length differs from the length a schema expects.
    error LengthMismatch(uint256 expected, uint256 actual);

    /// @notice Returns true if `size` bytes starting at `offset` fit inside `length` bytes.
    /// @dev Never overflows: `length - size` is only evaluated once `size <= length` holds.
    function inBounds(uint256 offset, uint256 size, uint256 length) internal pure returns (bool) {
        if (size > length) return false;
        unchecked {
            return offset <= length - size;
        }
    }

    /// @notice Reverts with `OutOfBounds` unless `size` bytes starting at `offset` fit inside `length` bytes.
    function checkRead(uint256 offset, uint256 size, uint256 length) internal pure {
        if (!inBounds(offset, size, length)) {
            revert OutOfBounds(offset, size, length);
        }
    }

    /// @notice Validates a read and returns the offset immediately after it.
    /// @dev The returned sum is safe to compute unchecked because `checkRead` guarantees
    ///      `offset + size <= length`, and `length` is itself a valid uint256.
    function end(uint256 offset, uint256 size, uint256 length) internal pure returns (uint256 next) {
        checkRead(offset, size, length);
        unchecked {
            next = offset + size;
        }
    }

    /// @notice Reverts with `LengthMismatch` unless `actual == expected`.
    function checkExactLength(uint256 expected, uint256 actual) internal pure {
        if (expected != actual) {
            revert LengthMismatch(expected, actual);
        }
    }

    /// @notice Number of bytes remaining after `offset`, or zero if `offset` is already past `length`.
    function remaining(uint256 offset, uint256 length) internal pure returns (uint256) {
        if (offset >= length) return 0;
        unchecked {
            return length - offset;
        }
    }
}
