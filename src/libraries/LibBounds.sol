// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title LibBounds
/// @notice Centralised bounds checks shared by the packed readers.
/// @dev All checks are written to be overflow-safe without relying on
///      checked arithmetic, so callers can use them inside unchecked blocks.
library LibBounds {
    /// @notice Thrown when a read of `size` bytes at `offset` exceeds `length`.
    error OutOfBounds(uint256 offset, uint256 size, uint256 length);

    /// @notice Thrown when a payload was not fully consumed.
    error TrailingBytes(uint256 consumed, uint256 length);

    /// @notice Reverts unless `[offset, offset + size)` lies within `[0, length)`.
    /// @dev Formulated as `size > length || offset > length - size` so that
    ///      neither operand can overflow regardless of input magnitude.
    function check(uint256 length, uint256 offset, uint256 size) internal pure {
        if (size > length || offset > length - size) {
            revert OutOfBounds(offset, size, length);
        }
    }

    /// @notice Returns true if `[offset, offset + size)` lies within `[0, length)`.
    function within(uint256 length, uint256 offset, uint256 size) internal pure returns (bool) {
        return size <= length && offset <= length - size;
    }

    /// @notice Reverts unless exactly `length` bytes were consumed.
    function checkExhausted(uint256 length, uint256 consumed) internal pure {
        if (consumed != length) {
            revert TrailingBytes(consumed, length);
        }
    }
}
