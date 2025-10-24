// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {LibBounds} from "./libraries/LibBounds.sol";
import {LibLoad} from "./libraries/LibLoad.sol";

/// @title PackedReader
/// @notice Cursor-based sequential reader over tightly packed byte blobs.
/// @dev Every read validates bounds via LibBounds and loads via LibLoad, so this
///      library contains no assembly of its own.
library PackedReader {
    struct Reader {
        bytes data;
        uint256 cursor;
    }

    /// @notice Creates a reader positioned at the start of `data`.
    function init(bytes memory data) internal pure returns (Reader memory r) {
        r.data = data;
        r.cursor = 0;
    }

    /// @notice Number of unread bytes.
    function remaining(Reader memory r) internal pure returns (uint256) {
        return LibBounds.remaining(r.cursor, r.data.length);
    }

    /// @notice True once every byte has been consumed.
    function isDone(Reader memory r) internal pure returns (bool) {
        return r.cursor >= r.data.length;
    }

    /// @notice Advances the cursor by `size` bytes without decoding.
    function skip(Reader memory r, uint256 size) internal pure {
        r.cursor = LibBounds.checkedEnd(r.cursor, size, r.data.length);
    }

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

    function readBytes32(Reader memory r) internal pure returns (bytes32 value) {
        uint256 start = r.cursor;
        r.cursor = LibBounds.checkedEnd(start, 32, r.data.length);
        value = LibLoad.loadWord(r.data, start);
    }

    /// @notice Reads `size` raw bytes into a new array.
    function readBytes(Reader memory r, uint256 size) internal pure returns (bytes memory) {
        uint256 start = r.cursor;
        r.cursor = LibBounds.checkedEnd(start, size, r.data.length);
        return LibLoad.slice(r.data, start, size);
    }

    /// @dev Shared path for all fixed-width integer reads (1..32 bytes).
    function _take(Reader memory r, uint256 size) private pure returns (uint256 value) {
        uint256 start = r.cursor;
        r.cursor = LibBounds.checkedEnd(start, size, r.data.length);
        value = LibLoad.loadRightAligned(r.data, start, size);
    }
}
