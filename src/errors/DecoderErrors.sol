// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @notice Thrown when a read of `size` bytes at `offset` exceeds a buffer of `length` bytes.
error OutOfBounds(uint256 offset, uint256 size, uint256 length);

/// @notice Thrown when advancing a cursor by `size` would overflow uint256.
error CursorOverflow(uint256 offset, uint256 size);

/// @notice Thrown when a payload length does not match the length implied by its schema.
error LengthMismatch(uint256 expected, uint256 actual);

/// @notice Thrown when a schema contains no fields.
error EmptySchema();

/// @notice Thrown when a schema references an unsupported field kind.
error UnknownFieldKind(uint8 kind);

/// @notice Thrown when a field is read with a kind that does not match the schema.
error FieldKindMismatch(uint256 index, uint8 expected, uint8 actual);
