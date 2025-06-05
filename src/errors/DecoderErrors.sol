// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title DecoderErrors
/// @notice Custom errors shared by every module in the calldatadecoder library.
/// @dev Declared at file level so libraries and contracts can import them
///      without an inheritance relationship.

/// @notice Thrown when a read would run past the end of the packed buffer.
/// @param offset Cursor position at which the read was attempted.
/// @param size Number of bytes the read required.
/// @param length Total length of the underlying buffer.
error OutOfBounds(uint256 offset, uint256 size, uint256 length);

/// @notice Thrown when a schema descriptor contains an unrecognised field tag.
/// @param tag The offending tag byte.
error UnknownFieldType(uint8 tag);

/// @notice Thrown when a payload length does not match the length implied by its schema.
/// @param expected Length in bytes computed from the schema.
/// @param actual Length in bytes of the supplied payload.
error LengthMismatch(uint256 expected, uint256 actual);

/// @notice Thrown when an empty schema descriptor is supplied.
error EmptySchema();

/// @notice Thrown when a field index is outside the bounds of a schema.
/// @param index Requested field index.
/// @param count Number of fields in the schema.
error FieldIndexOutOfRange(uint256 index, uint256 count);
