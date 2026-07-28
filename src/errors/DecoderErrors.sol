// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title DecoderErrors
/// @notice Shared custom errors used across the calldatadecoder libraries.
/// @dev Declared at file level so every library and contract can import them
///      without inheriting a common base. Custom errors are cheaper than
///      revert strings in both deployment size and runtime gas.

/// @notice A read of `size` bytes starting at `offset` would exceed `length`.
/// @param offset Byte offset at which the read was attempted.
/// @param size   Number of bytes requested.
/// @param length Total length of the underlying buffer.
error OutOfBounds(uint256 offset, uint256 size, uint256 length);

/// @notice The payload length does not match the length implied by a schema.
/// @param expected Length in bytes computed from the schema descriptor.
/// @param actual   Length in bytes of the supplied payload.
error LengthMismatch(uint256 expected, uint256 actual);

/// @notice A schema descriptor contains an unknown field kind tag.
/// @param kind The raw, unrecognised tag value.
error InvalidFieldKind(uint8 kind);

/// @notice A schema descriptor declares more fields than are supported.
/// @param fields Number of fields declared.
/// @param max    Maximum number of fields allowed.
error SchemaTooLarge(uint256 fields, uint256 max);

/// @notice A schema descriptor declares zero fields.
error EmptySchema();

/// @notice Decoding finished but bytes remain unconsumed in strict mode.
/// @param consumed Number of bytes read by the cursor.
/// @param length   Total length of the payload.
error TrailingBytes(uint256 consumed, uint256 length);
