// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {FieldKind} from "../../src/types/FieldKind.sol";

/// @title PackedBuilder
/// @notice Test-only helper for assembling tightly packed payloads, so tests
///         and fuzz cases can build inputs without hand-writing abi.encodePacked
///         sequences everywhere.
library PackedBuilder {
    function u8(bytes memory buf, uint8 v) internal pure returns (bytes memory) {
        return bytes.concat(buf, bytes1(v));
    }

    function u16(bytes memory buf, uint16 v) internal pure returns (bytes memory) {
        return bytes.concat(buf, bytes2(v));
    }

    function u32(bytes memory buf, uint32 v) internal pure returns (bytes memory) {
        return bytes.concat(buf, bytes4(v));
    }

    function u256(bytes memory buf, uint256 v) internal pure returns (bytes memory) {
        return bytes.concat(buf, bytes32(v));
    }

    function addr(bytes memory buf, address v) internal pure returns (bytes memory) {
        return bytes.concat(buf, bytes20(v));
    }

    function b32(bytes memory buf, bytes32 v) internal pure returns (bytes memory) {
        return bytes.concat(buf, v);
    }

    /// @notice Appends the low `kind.width()` bytes of a right-aligned word.
    /// @dev Mirrors the return convention of ICalldataDecoder.decodeWithSchema,
    ///      which makes round-trip fuzzing straightforward.
    function append(bytes memory buf, FieldKind kind, bytes32 word) internal pure returns (bytes memory) {
        uint256 w = kind.width();
        bytes memory out = new bytes(w);
        uint256 start = 32 - w;
        for (uint256 i; i < w; ) {
            out[i] = word[start + i];
            unchecked {
                ++i;
            }
        }
        return bytes.concat(buf, out);
    }

    /// @notice Masks a raw word so it fits the value range of `kind`.
    /// @dev Useful for turning unconstrained fuzz inputs into values that
    ///      survive a pack/unpack round trip unchanged.
    function normalize(FieldKind kind, bytes32 word) internal pure returns (bytes32) {
        uint256 w = kind.width();
        if (w == 32) return word;
        uint256 mask = (uint256(1) << (w * 8)) - 1;
        return bytes32(uint256(word) & mask);
    }
}
