// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {LibBounds} from "./libraries/LibBounds.sol";
import {LibLoad} from "./libraries/LibLoad.sol";

/// @title PackedReader
/// @notice Cursor-based sequential reader for tightly packed byte blobs.
/// @dev Every read goes through `_advance`, which performs the bounds check
///      once and moves the cursor. The actual memory access is delegated to
///      LibLoad so this library contains no inline assembly of its own.
library PackedReader {
    struct Reader {
        bytes data;
        uint256 cursor;
    }

    /// @notice Creates a reader positioned at the start of `data`.
    function from(bytes memory data) internal pure returns (Reader memory r) {
        r.data = data;
    }

    /// @dev Validates that `size` bytes remain, advances the cursor and
    ///      returns the offset the read should start at.
    function _advance(Reader memory r, uint256 size) private pure returns (uint256 offset) {
        offset = r.cursor;
        LibBounds.check(r.data.length, offset, size);
        unchecked {
            r.cursor = offset + size;
        }
    }

    function readUint8(Reader memory r) internal pure returns (uint8) {
        return uint8(LibLoad.loadUint(r.data, _advance(r, 1), 1));
    }

    function readUint16(Reader memory r) internal pure returns (uint16) {
        return uint16(LibLoad.loadUint(r.data, _advance(r, 2), 2));
    }

    function readUint32(Reader memory r) internal pure returns (uint32) {
        return uint32(LibLoad.loadUint(r.data, _advance(r, 4), 4));
    }

    function readUint256(Reader memory r) internal pure returns (uint256) {
        return uint256(LibLoad.loadWord(r.data, _advance(r, 32)));
    }

    function readAddress(Reader memory r) internal pure returns (address) {
        return LibLoad.loadAddress(r.data, _advance(r, 20));
    }

    function readBytes32(Reader memory r) internal pure returns (bytes32) {
        return LibLoad.loadWord(r.data, _advance(r, 32));
    }

    /// @notice Advances the cursor by `size` bytes without reading.
    function skip(Reader memory r, uint256 size) internal pure {
        _advance(r, size);
    }

    /// @notice Number of unread bytes left in the buffer.
    function remaining(Reader memory r) internal pure returns (uint256) {
        unchecked {
            return r.data.length - r.cursor;
        }
    }

    /// @notice True once every byte has been consumed.
    function isDone(Reader memory r) internal pure returns (bool) {
        return r.cursor == r.data.length;
    }

    /// @notice Reverts if any bytes are left unread.
    function finish(Reader memory r) internal pure {
        LibBounds.checkExhausted(r.data.length, r.cursor);
    }
}
