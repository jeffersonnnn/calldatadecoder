// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/// @title FieldKind
/// @notice Enumerates the primitive field types that can appear in a packed
///         calldata blob. Shared by the cursor reader, the schema validator,
///         and the external decoder contract.
enum FieldKind {
    Uint8,
    Uint16,
    Uint32,
    Uint256,
    Address,
    Bytes32
}

/// @title FieldKindLib
/// @notice Helpers for reasoning about the on-wire size of each FieldKind.
library FieldKindLib {
    /// @notice Returns the number of bytes a field of `kind` occupies in a
    ///         tightly packed payload.
    /// @dev Out-of-range enum values cannot reach this function because the
    ///      compiler inserts a conversion check (Panic 0x21).
    function width(FieldKind kind) internal pure returns (uint256) {
        if (kind == FieldKind.Uint8) return 1;
        if (kind == FieldKind.Uint16) return 2;
        if (kind == FieldKind.Uint32) return 4;
        if (kind == FieldKind.Address) return 20;
        // Uint256 and Bytes32 both occupy a full word.
        return 32;
    }

    /// @notice Sums the widths of a sequence of field kinds, giving the exact
    ///         byte length a payload described by `kinds` must have.
    function totalWidth(FieldKind[] memory kinds) internal pure returns (uint256 total) {
        uint256 len = kinds.length;
        for (uint256 i; i < len; ) {
            total += width(kinds[i]);
            unchecked {
                ++i;
            }
        }
    }
}

using FieldKindLib for FieldKind global;
