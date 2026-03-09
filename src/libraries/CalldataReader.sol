// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title CalldataReader
/// @notice Cursor-based reader that decodes packed fields directly from a
///         `bytes calldata` slice without copying it into memory first.
/// @dev The memory-based `PackedReader` copies the payload into memory. This
///      library reads with `calldataload` against absolute calldata offsets,
///      which saves the copy cost when the payload arrives as an external
///      function argument.
///
///      Every read is bounds checked against the end of the slice. That end
///      can be before the end of the transaction calldata.
library CalldataReader {
    /// @notice Thrown when a read of `size` bytes at relative `position`
    ///         would go past a payload of `length` bytes.
    error CalldataReaderOutOfBounds(uint256 position, uint256 size, uint256 length);

    /// @notice Thrown by `expectEnd` when unread bytes are left over.
    error CalldataReaderNotExhausted(uint256 remaining);

    /// @notice Read cursor over a calldata slice.
    /// @dev All three fields are absolute calldata offsets.
    struct CdCursor {
        uint256 start;
        uint256 pos;
        uint256 end;
    }

    /// @notice Creates a cursor at the first byte of `data`.
    function cursor(bytes calldata data) internal pure returns (CdCursor memory c) {
        uint256 start;
        uint256 len;
        assembly {
            start := data.offset
            len := data.length
        }
        c.start = start;
        c.pos = start;
        c.end = start + len;
    }

    /// @notice Number of bytes consumed so far.
    function consumed(CdCursor memory c) internal pure returns (uint256) {
        return c.pos - c.start;
    }

    /// @notice Number of bytes not yet read.
    function remaining(CdCursor memory c) internal pure returns (uint256) {
        return c.end - c.pos;
    }

    /// @notice Total length of the underlying slice.
    function length(CdCursor memory c) internal pure returns (uint256) {
        return c.end - c.start;
    }

    /// @notice Reverts unless the whole slice has been consumed.
    function expectEnd(CdCursor memory c) internal pure {
        if (c.pos != c.end) revert CalldataReaderNotExhausted(c.end - c.pos);
    }

    /// @notice Moves the cursor forward by `size` bytes without reading them.
    function skip(CdCursor memory c, uint256 size) internal pure {
        _advance(c, size);
    }

    function readUint8(CdCursor memory c) internal pure returns (uint8 v) {
        uint256 ptr = _advance(c, 1);
        assembly {
            v := shr(248, calldataload(ptr))
        }
    }

    function readUint16(CdCursor memory c) internal pure returns (uint16 v) {
        uint256 ptr = _advance(c, 2);
        assembly {
            v := shr(240, calldataload(ptr))
        }
    }

    function readUint32(CdCursor memory c) internal pure returns (uint32 v) {
        uint256 ptr = _advance(c, 4);
        assembly {
            v := shr(224, calldataload(ptr))
        }
    }

    function readUint256(CdCursor memory c) internal pure returns (uint256 v) {
        uint256 ptr = _advance(c, 32);
        assembly {
            v := calldataload(ptr)
        }
    }

    function readAddress(CdCursor memory c) internal pure returns (address v) {
        uint256 ptr = _advance(c, 20);
        assembly {
            v := shr(96, calldataload(ptr))
        }
    }

    function readBytes32(CdCursor memory c) internal pure returns (bytes32 v) {
        uint256 ptr = _advance(c, 32);
        assembly {
            v := calldataload(ptr)
        }
    }

    /// @notice Returns the next `len` bytes as a calldata slice. Nothing is copied.
    function readBytes(CdCursor memory c, uint256 len) internal pure returns (bytes calldata out) {
        uint256 ptr = _advance(c, len);
        assembly {
            out.offset := ptr
            out.length := len
        }
    }

    /// @dev Bounds-checks a read of `size` bytes, moves the cursor past them,
    ///      and returns the absolute offset where the read starts.
    function _advance(CdCursor memory c, uint256 size) private pure returns (uint256 ptr) {
        ptr = c.pos;
        if (size > c.end - ptr) {
            revert CalldataReaderOutOfBounds(ptr - c.start, size, c.end - c.start);
        }
        unchecked {
            c.pos = ptr + size;
        }
    }
}
