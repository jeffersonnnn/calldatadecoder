// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {LibBounds} from "./libraries/LibBounds.sol";

/// @title PackedReader
/// @notice Cursor-based reader that sequentially extracts big-endian packed fields
///         (as produced by `abi.encodePacked`) from a memory byte array.
library PackedReader {
    struct Reader {
        bytes data;
        uint256 offset;
    }

    // ---------------------------------------------------------------------
    // Construction / cursor helpers
    // ---------------------------------------------------------------------

    function from(bytes memory data) internal pure returns (Reader memory r) {
        r.data = data;
        r.offset = 0;
    }

    function remaining(Reader memory r) internal pure returns (uint256) {
        return LibBounds.remaining(r.offset, r.data.length);
    }

    function done(Reader memory r) internal pure returns (bool) {
        return r.offset >= r.data.length;
    }

    function skip(Reader memory r, uint256 size) internal pure {
        r.offset = LibBounds.advance(r.offset, size, r.data.length);
    }

    // ---------------------------------------------------------------------
    // Typed reads
    // ---------------------------------------------------------------------

    function readUint8(Reader memory r) internal pure returns (uint8) {
        return uint8(_take(r, 1));
    }

    function readUint16(Reader memory r) internal pure returns (uint16) {
        return uint16(_take(r, 2));
    }

    function readUint32(Reader memory r) internal pure returns (uint32) {
        return uint32(_take(r, 4));
    }

    function readUint256(Reader memory r) internal pure returns (uint256) {
        return _take(r, 32);
    }

    function readAddress(Reader memory r) internal pure returns (address) {
        return address(uint160(_take(r, 20)));
    }

    function readBytes32(Reader memory r) internal pure returns (bytes32) {
        return bytes32(_take(r, 32));
    }

    // ---------------------------------------------------------------------
    // Internal primitive
    // ---------------------------------------------------------------------

    /// @dev Single bounds-checked load used by every typed reader. Reads `size`
    ///      bytes (1..32) at the cursor, right-aligns them, and advances.
    function _take(Reader memory r, uint256 size) private pure returns (uint256 value) {
        bytes memory data = r.data;
        uint256 start = r.offset;
        r.offset = LibBounds.advance(start, size, data.length);

        /// @solidity memory-safe-assembly
        assembly {
            value := shr(shl(3, sub(32, size)), mload(add(add(data, 0x20), start)))
        }
    }
}
