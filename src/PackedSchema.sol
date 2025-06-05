// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {UnknownFieldType, LengthMismatch, EmptySchema, FieldIndexOutOfRange} from "./errors/DecoderErrors.sol";

/// @title PackedSchema
/// @notice Describes the expected layout of a packed calldata blob.
/// @dev A schema is a `bytes` value in which every byte is a field tag.
///      For example, `hex"010205"` describes a payload laid out as
///      `uint8 | uint16 | address`, i.e. 1 + 2 + 20 = 23 bytes.
///      Tag `0x00` is intentionally reserved as invalid so zeroed memory
///      is never mistaken for a valid descriptor.
library PackedSchema {
    uint8 internal constant UINT8 = 0x01;
    uint8 internal constant UINT16 = 0x02;
    uint8 internal constant UINT32 = 0x03;
    uint8 internal constant UINT256 = 0x04;
    uint8 internal constant ADDRESS = 0x05;
    uint8 internal constant BYTES32 = 0x06;

    /// @notice Returns the packed byte width for a field tag.
    /// @param tag Field tag from a schema descriptor.
    /// @return size Number of bytes the field occupies in a packed payload.
    function fieldSize(uint8 tag) internal pure returns (uint256 size) {
        if (tag == UINT8) return 1;
        if (tag == UINT16) return 2;
        if (tag == UINT32) return 4;
        if (tag == UINT256) return 32;
        if (tag == ADDRESS) return 20;
        if (tag == BYTES32) return 32;
        revert UnknownFieldType(tag);
    }

    /// @notice Number of fields described by a schema.
    function fieldCount(bytes memory schema) internal pure returns (uint256) {
        return schema.length;
    }

    /// @notice Returns the tag of the field at `index`.
    function fieldAt(bytes memory schema, uint256 index) internal pure returns (uint8) {
        if (index >= schema.length) revert FieldIndexOutOfRange(index, schema.length);
        return uint8(schema[index]);
    }

    /// @notice Computes the total payload length implied by a schema.
    /// @dev Reverts on an empty schema or any unknown tag.
    function expectedLength(bytes memory schema) internal pure returns (uint256 total) {
        uint256 n = schema.length;
        if (n == 0) revert EmptySchema();
        for (uint256 i; i < n;) {
            total += fieldSize(uint8(schema[i]));
            unchecked {
                ++i;
            }
        }
    }

    /// @notice Computes the byte offset at which field `index` begins.
    function fieldOffset(bytes memory schema, uint256 index) internal pure returns (uint256 offset) {
        if (index >= schema.length) revert FieldIndexOutOfRange(index, schema.length);
        for (uint256 i; i < index;) {
            offset += fieldSize(uint8(schema[i]));
            unchecked {
                ++i;
            }
        }
    }

    /// @notice Validates that a payload of `payloadLength` bytes matches the schema exactly.
    /// @return expected The schema's expected payload length.
    function validate(bytes memory schema, uint256 payloadLength) internal pure returns (uint256 expected) {
        expected = expectedLength(schema);
        if (expected != payloadLength) revert LengthMismatch(expected, payloadLength);
    }

    /// @notice Non-reverting variant of {validate}.
    /// @dev Still reverts on malformed schemas (empty or unknown tags), since
    ///      those indicate a programming error rather than bad input.
    function matches(bytes memory schema, uint256 payloadLength) internal pure returns (bool) {
        return expectedLength(schema) == payloadLength;
    }
}
