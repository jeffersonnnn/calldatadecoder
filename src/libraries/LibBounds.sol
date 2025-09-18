// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title LibBounds
/// @notice Overflow-safe bounds checks shared by the cursor reader and the
///         schema validator. Keeping them here means every decoding path
///         applies the same rules.
library LibBounds {
    /// @notice Thrown when a read of `size` bytes at `offset` would exceed `length`.
    error ReadOutOfBounds(uint256 offset, uint256 size, uint256 length);

    /// @notice Thrown when a fixed-width read is requested with a width outside 1..32.
    error InvalidWidth(uint256 width);

    /// @notice Ensures `size` bytes can be read at `offset` from a buffer of `length` bytes.
    /// @return end The offset immediately after the read (offset + size).
    function requireReadable(uint256 offset, uint256 size, uint256 length) internal pure returns (uint256 end) {
        unchecked {
            end = offset + size;
        }
        if (end < offset || end > length) {
            revert ReadOutOfBounds(offset, size, length);
        }
    }

    /// @notice Ensures a fixed-width word read uses a width between 1 and 32 bytes.
    function requireWidth(uint256 width) internal pure {
        if (width == 0 || width > 32) {
            revert InvalidWidth(width);
        }
    }

    /// @notice Number of unread bytes left after `offset`. Returns zero if the
    ///         offset is already at or past the end of the buffer.
    function remaining(uint256 offset, uint256 length) internal pure returns (uint256) {
        unchecked {
            return offset >= length ? 0 : length - offset;
        }
    }
}
