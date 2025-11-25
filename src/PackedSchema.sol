// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {FieldKind, FieldKindLib} from "./types/FieldKind.sol";

/// @title PackedSchema
/// @notice Validates and decodes packed payloads against a compact schema
///         descriptor. A schema is a byte string where each byte is the raw
///         value of a FieldKind, describing the payload layout in order.
/// @dev Decoded values are returned as right-aligned words for numeric and
///      address kinds, and as raw words for Bytes32, mirroring how abi.decode
///      would place them on the stack.
library PackedSchema {
    using FieldKindLib for FieldKind;

    /// @notice Maximum number of fields a single schema may describe.
    uint256 internal constant MAX_FIELDS = 64;

    error EmptySchema();
    error SchemaTooLong(uint256 fields, uint256 maxFields);
    error LengthMismatch(uint256 expected, uint256 actual);

    /// @notice Computes the total packed length implied by a schema.
    function expectedLength(bytes memory schema) internal pure returns (uint256 total) {
        uint256 n = schema.length;
        if (n == 0) revert EmptySchema();
        if (n > MAX_FIELDS) revert SchemaTooLong(n, MAX_FIELDS);

        for (uint256 i; i < n; ) {
            total += FieldKindLib.fromByte(uint8(schema[i])).size();
            unchecked {
                ++i;
            }
        }
    }

    /// @notice Reverts unless `payload` has exactly the length described by `schema`.
    function validate(bytes memory schema, bytes memory payload) internal pure {
        uint256 expected = expectedLength(schema);
        if (payload.length != expected) revert LengthMismatch(expected, payload.length);
    }

    /// @notice Non-reverting variant of `validate` for well-formed schemas.
    /// @dev Still reverts if the schema itself is malformed.
    function isValid(bytes memory schema, bytes memory payload) internal pure returns (bool) {
        return payload.length == expectedLength(schema);
    }

    /// @notice Returns a stable identifier for a schema descriptor.
    function id(bytes memory schema) internal pure returns (bytes32) {
        return keccak256(schema);
    }

    /// @notice Validates `payload` against `schema` and decodes every field.
    /// @return values One word per schema field, in schema order.
    function decode(bytes memory schema, bytes memory payload)
        internal
        pure
        returns (bytes32[] memory values)
    {
        validate(schema, payload);

        uint256 n = schema.length;
        values = new bytes32[](n);
        uint256 offset;

        for (uint256 i; i < n; ) {
            uint256 width = FieldKind(uint8(schema[i])).size();
            bytes32 word;
            assembly {
                // Load a full word at the field start, then shift the field
                // down so it is right-aligned. For 32-byte fields the shift is 0.
                word := shr(sub(256, shl(3, width)), mload(add(add(payload, 0x20), offset)))
            }
            values[i] = word;
            unchecked {
                offset += width;
                ++i;
            }
        }
    }
}
