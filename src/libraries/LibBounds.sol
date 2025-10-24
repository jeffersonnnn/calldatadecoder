// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {OutOfBounds} from "../errors/DecoderErrors.sol";

/// @title LibBounds
/// @notice Overflow-safe range checks for packed buffers.
/// @dev All checks are expressed as `size <= length && offset <= length - size`,
///      which avoids computing `offset + size` and therefore cannot overflow.
library LibBounds {
    /// @notice Returns true if `[offset, offset + size)` fits within `length`.
    function fits(uint256 offset, uint256 size, uint256 length) internal pure returns (bool) {
        return size <= length && offset <= length - size;
    }

    /// @notice Reverts with `OutOfBounds` if the range does not fit within `length`.
    function check(uint256 offset, uint256 size, uint256 length) internal pure {
        if (!fits(offset, size, length)) {
            revert OutOfBounds(offset, size, length);
        }
    }

    /// @notice Checks the range and returns the exclusive end offset.
    /// @dev Addition is unchecked because `check` guarantees `offset + size <= length`.
    function checkedEnd(uint256 offset, uint256 size, uint256 length) internal pure returns (uint256 end) {
        check(offset, size, length);
        unchecked {
            end = offset + size;
        }
    }

    /// @notice Bytes remaining after `offset`, or zero if `offset` is past the end.
    function remaining(uint256 offset, uint256 length) internal pure returns (uint256) {
        unchecked {
            return offset >= length ? 0 : length - offset;
        }
    }
}
