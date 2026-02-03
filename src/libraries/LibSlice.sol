// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title LibSlice
/// @notice Bounds-checked extraction of raw byte ranges and uint16 length-prefixed
///         dynamic fields from packed payloads, in both memory and calldata.
/// @dev Complements the fixed-width readers by supporting variable-length segments
///      such as embedded signatures or nested packed blobs.
library LibSlice {
    /// @notice Thrown when a requested range does not fit inside the source buffer.
    /// @param offset Start of the requested range.
    /// @param length Number of bytes requested.
    /// @param available Total length of the source buffer.
    error SliceOutOfBounds(uint256 offset, uint256 length, uint256 available);

    /// @dev Size in bytes of the length prefix used by the `*Prefixed16` readers.
    uint256 internal constant PREFIX16_SIZE = 2;

    /// @notice Reverts unless `[offset, offset + length)` lies within `available` bytes.
    /// @dev Written to avoid overflow on `offset + length`.
    function checkRange(uint256 available, uint256 offset, uint256 length) internal pure {
        if (length > available || offset > available - length) {
            revert SliceOutOfBounds(offset, length, available);
        }
    }

    // ---------------------------------------------------------------------
    // Memory
    // ---------------------------------------------------------------------

    /// @notice Copies `length` bytes starting at `offset` into a new memory buffer.
    function slice(bytes memory data, uint256 offset, uint256 length)
        internal
        pure
        returns (bytes memory out)
    {
        checkRange(data.length, offset, length);
        out = new bytes(length);
        if (length == 0) return out;

        assembly ("memory-safe") {
            let src := add(add(data, 0x20), offset)
            let dst := add(out, 0x20)
            for { let i := 0 } lt(i, length) { i := add(i, 0x20) } {
                mstore(add(dst, i), mload(add(src, i)))
            }
            // Clear any bytes copied past `length` in the final word so the
            // padding region of `out` is zeroed.
            let rem := and(length, 0x1f)
            if rem {
                let tail := add(dst, sub(length, rem))
                let mask := not(sub(shl(mul(sub(0x20, rem), 8), 1), 1))
                mstore(tail, and(mload(tail), mask))
            }
        }
    }

    /// @notice Reads a big-endian uint16 at `offset` from a memory buffer.
    function readUint16(bytes memory data, uint256 offset) internal pure returns (uint16 value) {
        checkRange(data.length, offset, PREFIX16_SIZE);
        assembly ("memory-safe") {
            value := shr(240, mload(add(add(data, 0x20), offset)))
        }
    }

    /// @notice Reads a uint16 length prefix followed by that many bytes.
    /// @return out The extracted payload (without its prefix).
    /// @return next Offset immediately after the extracted payload.
    function readPrefixed16(bytes memory data, uint256 offset)
        internal
        pure
        returns (bytes memory out, uint256 next)
    {
        uint256 length = readUint16(data, offset);
        uint256 start = offset + PREFIX16_SIZE;
        out = slice(data, start, length);
        next = start + length;
    }

    // ---------------------------------------------------------------------
    // Calldata
    // ---------------------------------------------------------------------

    /// @notice Returns a zero-copy calldata view of `length` bytes at `offset`.
    function sliceCalldata(bytes calldata data, uint256 offset, uint256 length)
        internal
        pure
        returns (bytes calldata)
    {
        checkRange(data.length, offset, length);
        return data[offset:offset + length];
    }

    /// @notice Reads a big-endian uint16 at `offset` from calldata.
    function readUint16Calldata(bytes calldata data, uint256 offset)
        internal
        pure
        returns (uint16 value)
    {
        checkRange(data.length, offset, PREFIX16_SIZE);
        assembly {
            value := shr(240, calldataload(add(data.offset, offset)))
        }
    }

    /// @notice Calldata variant of {readPrefixed16}; returns a zero-copy view.
    function readPrefixed16Calldata(bytes calldata data, uint256 offset)
        internal
        pure
        returns (bytes calldata out, uint256 next)
    {
        uint256 length = readUint16Calldata(data, offset);
        uint256 start = offset + PREFIX16_SIZE;
        out = sliceCalldata(data, start, length);
        next = start + length;
    }
}
