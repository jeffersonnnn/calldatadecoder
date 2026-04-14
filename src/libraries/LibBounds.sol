// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {OutOfBounds} from "../errors/DecoderErrors.sol";

/// @title LibBounds
/// @notice Overflow-safe range checks shared by every reader in the package.
/// @dev All helpers are `internal pure` so they inline into the caller.
library LibBounds {
    /// @notice Returns true when `[offset, offset + size)` lies within a buffer of `length` bytes.
    /// @dev Written as `offset <= length - size` so the addition can never overflow.
    function inRange(uint256 offset, uint256 size, uint256 length) internal pure returns (bool) {
        return size <= length && offset <= length - size;
    }

    /// @notice Reverts with `OutOfBounds` unless the range fits inside the buffer.
    function check(uint256 offset, uint256 size, uint256 length) internal pure {
        if (!inRange(offset, size, length)) revert OutOfBounds(offset, size, length);
    }

    /// @notice Checks the range and returns the end offset (`offset + size`).
    /// @dev Safe to compute unchecked because `check` guarantees `offset + size <= length`.
    function advance(uint256 offset, uint256 size, uint256 length) internal pure returns (uint256 next) {
        check(offset, size, length);
        unchecked {
            next = offset + size;
        }
    }

    /// @notice Number of bytes left after `offset`, or zero if the offset is past the end.
    function remaining(uint256 offset, uint256 length) internal pure returns (uint256) {
        unchecked {
            return offset >= length ? 0 : length - offset;
        }
    }
}
