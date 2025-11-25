// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @notice Primitive field kinds supported by packed payload schemas.
/// @dev The numeric value of each kind is its on-the-wire schema byte, so
///      the order of members MUST NOT change once schemas are published.
enum FieldKind {
    Uint8,
    Uint16,
    Uint32,
    Uint256,
    Address,
    Bytes32
}

/// @title FieldKindLib
/// @notice Helpers for working with FieldKind values inside schema descriptors.
library FieldKindLib {
    /// @notice Thrown when a schema byte does not map to a known FieldKind.
    error UnknownFieldKind(uint8 raw);

    /// @notice Highest valid raw value for a FieldKind.
    uint8 internal constant MAX_KIND = uint8(FieldKind.Bytes32);

    /// @notice Returns the packed byte width of a field kind.
    function size(FieldKind kind) internal pure returns (uint256) {
        if (kind == FieldKind.Uint8) return 1;
        if (kind == FieldKind.Uint16) return 2;
        if (kind == FieldKind.Uint32) return 4;
        if (kind == FieldKind.Address) return 20;
        // Uint256 and Bytes32 both occupy a full word.
        return 32;
    }

    /// @notice Safely converts a raw schema byte into a FieldKind.
    /// @dev Casting an out-of-range integer to an enum panics; this reverts
    ///      with a descriptive custom error instead.
    function fromByte(uint8 raw) internal pure returns (FieldKind) {
        if (raw > MAX_KIND) revert UnknownFieldKind(raw);
        return FieldKind(raw);
    }
}
