// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title LibBounds
/// @notice Overflow-safe range checks used by the packed readers before any
///         memory or calldata load is performed.
/// @dev Earlier versions computed `offset + size` inside an `unchecked` block
///      and compared the sum against `length`. A large `offset` or `size`
///      could wrap the sum to a small value and pass the check, which let a
///      cursor read past the end of the payload. All checks are now written
///      as subtraction from `length`, which cannot wrap once
///      `offset <= length` has been established.
library LibBounds {
    /// @notice Thrown when a read of `size` bytes at `offset` does not fit in `length`.
    error OutOfBounds(uint256 offset, uint256 size, uint256 length);

    /// @notice Ensures `[offset, offset + size)` is contained in `[0, length)`.
    /// @return end The exclusive end of the range (`offset + size`).
    function checkRange(uint256 offset, uint256 size, uint256 length) internal pure returns (uint256 end) {
        if (offset > length || size > length - offset) {
            revert OutOfBounds(offset, size, length);
        }
        unchecked {
            // Safe: offset + size <= length per the check above.
            end = offset + size;
        }
    }

    /// @notice Returns true when `[offset, offset + size)` fits in `length`.
    ///         Never reverts and never overflows.
    function inRange(uint256 offset, uint256 size, uint256 length) internal pure returns (bool) {
        return offset <= length && size <= length - offset;
    }

    /// @notice Number of bytes left after `offset`.
    /// @dev Reverts if the cursor has already moved past the end.
    function remaining(uint256 offset, uint256 length) internal pure returns (uint256) {
        if (offset > length) {
            revert OutOfBounds(offset, 0, length);
        }
        unchecked {
            return length - offset;
        }
    }
}
