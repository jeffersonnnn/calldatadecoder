// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title PackedReader
/// @notice Sequential, bounds-checked reader for tightly packed byte payloads.
/// @dev Values are read big-endian, matching the layout produced by `abi.encodePacked`.
///      All assembly is confined to `_readWord`, so callers never need to write any.
library PackedReader {
    /// @notice Thrown when a read would go past the end of the payload.
    error OutOfBounds(uint256 offset, uint256 size, uint256 length);
    /// @notice Thrown when a payload's length does not match its schema.
    error SchemaLengthMismatch(uint256 expected, uint256 actual);
    /// @notice Thrown when a schema byte is not a known FieldType.
    error InvalidFieldType(uint8 fieldType);
    /// @notice Thrown when a payload has unread bytes left after decoding.
    error TrailingBytes(uint256 remaining);

    /// @notice Field type codes used in schema descriptors (one byte per field).
    enum FieldType {
        Uint8, // 0 -> 1 byte
        Uint16, // 1 -> 2 bytes
        Uint32, // 2 -> 4 bytes
        Uint256, // 3 -> 32 bytes
        Address, // 4 -> 20 bytes
        Bytes32 // 5 -> 32 bytes
    }

    /// @notice Read position within a payload held in memory.
    struct Cursor {
        bytes data;
        uint256 offset;
    }

    // ---------------------------------------------------------------------
    // Cursor construction & state
    // ---------------------------------------------------------------------

    /// @notice Creates a cursor positioned at the start of `data`.
    function from(bytes memory data) internal pure returns (Cursor memory c) {
        c.data = data;
        c.offset = 0;
    }

    /// @notice Returns the number of bytes not yet read.
    function remaining(Cursor memory c) internal pure returns (uint256) {
        return c.data.length - c.offset;
    }

    /// @notice Advances the cursor by `size` bytes without reading them.
    function skip(Cursor memory c, uint256 size) internal pure {
        uint256 end = c.offset + size;
        if (end > c.data.length) revert OutOfBounds(c.offset, size, c.data.length);
        c.offset = end;
    }

    /// @notice Reverts if any bytes are left unread.
    function requireFullyConsumed(Cursor memory c) internal pure {
        uint256 left = c.data.length - c.offset;
        if (left != 0) revert TrailingBytes(left);
    }

    // ---------------------------------------------------------------------
    // Typed readers
    // ---------------------------------------------------------------------

    function readUint8(Cursor memory c) internal pure returns (uint8) {
        return uint8(_readWord(c, 1) >> 248);
    }

    function readUint16(Cursor memory c) internal pure returns (uint16) {
        return uint16(_readWord(c, 2) >> 240);
    }

    function readUint32(Cursor memory c) internal pure returns (uint32) {
        return uint32(_readWord(c, 4) >> 224);
    }

    function readUint256(Cursor memory c) internal pure returns (uint256) {
        return _readWord(c, 32);
    }

    function readAddress(Cursor memory c) internal pure returns (address) {
        return address(uint160(_readWord(c, 20) >> 96));
    }

    function readBytes32(Cursor memory c) internal pure returns (bytes32) {
        return bytes32(_readWord(c, 32));
    }

    // ---------------------------------------------------------------------
    // Schema descriptor mode
    // ---------------------------------------------------------------------

    /// @notice Returns the size in bytes of a field type code.
    function fieldSize(uint8 fieldType) internal pure returns (uint256) {
        if (fieldType == uint8(FieldType.Uint8)) return 1;
        if (fieldType == uint8(FieldType.Uint16)) return 2;
        if (fieldType == uint8(FieldType.Uint32)) return 4;
        if (fieldType == uint8(FieldType.Uint256)) return 32;
        if (fieldType == uint8(FieldType.Address)) return 20;
        if (fieldType == uint8(FieldType.Bytes32)) return 32;
        revert InvalidFieldType(fieldType);
    }

    /// @notice Returns the total payload length that `schema` describes.
    function schemaLength(bytes memory schema) internal pure returns (uint256 total) {
        for (uint256 i; i < schema.length; ++i) {
            total += fieldSize(uint8(schema[i]));
        }
    }

    /// @notice Reverts unless `data` is exactly the length that `schema` describes.
    function validate(bytes memory data, bytes memory schema) internal pure {
        uint256 expected = schemaLength(schema);
        if (data.length != expected) revert SchemaLengthMismatch(expected, data.length);
    }

    /// @notice Reads a single field of the given type at the cursor.
    /// @return value Integers and addresses are right-aligned; bytes32 is returned unchanged.
    function readField(Cursor memory c, uint8 fieldType) internal pure returns (bytes32 value) {
        uint256 size = fieldSize(fieldType);
        uint256 word = _readWord(c, size);
        if (size == 32) return bytes32(word);
        return bytes32(word >> (256 - size * 8));
    }

    /// @notice Validates `data` against `schema`, then decodes every field.
    function decodeWithSchema(bytes memory data, bytes memory schema)
        internal
        pure
        returns (bytes32[] memory values)
    {
        validate(data, schema);
        Cursor memory c = from(data);
        values = new bytes32[](schema.length);
        for (uint256 i; i < schema.length; ++i) {
            values[i] = readField(c, uint8(schema[i]));
        }
    }

    // ---------------------------------------------------------------------
    // Internal
    // ---------------------------------------------------------------------

    /// @dev Loads the 32-byte word at the cursor, then advances the cursor by `size`.
    ///      The value sits in the high-order `size` bytes; callers shift it down.
    ///      Any bytes loaded past `size` are discarded by those shifts, so reading
    ///      past the end of the buffer in memory is safe.
    function _readWord(Cursor memory c, uint256 size) private pure returns (uint256 word) {
        uint256 off = c.offset;
        bytes memory data = c.data;
        uint256 end = off + size;
        if (end > data.length) revert OutOfBounds(off, size, data.length);
        assembly ("memory-safe") {
            word := mload(add(add(data, 0x20), off))
        }
        c.offset = end;
    }
}
