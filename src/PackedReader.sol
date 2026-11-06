// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {LibBounds} from "./libraries/LibBounds.sol";
import {LibLoad} from "./libraries/LibLoad.sol";

/// @title PackedReader
/// @notice Cursor-based reader that sequentially extracts fixed-width values
///         from a tightly packed (`abi.encodePacked`-style) byte buffer.
/// @dev Every typed reader funnels through `_readUint`, which performs a
///      single bounds check and a single word load. This keeps the gas
///      profile uniform across widths and leaves one place to audit.
library PackedReader {
    struct Reader {
        bytes data;
        uint256 cursor;
    }

    /// @notice Creates a reader positioned at the start of `data`.
    function from(bytes memory data) internal pure returns (Reader memory r) {
        r.data = data;
    }

    /// @notice Number of unread bytes left in the buffer.
    function remaining(Reader memory r) internal pure returns (uint256) {
        unchecked {
            return r.data.length - r.cursor;
        }
    }

    /// @notice True once every byte of the buffer has been consumed.
    function isDone(Reader memory r) internal pure returns (bool) {
        return r.cursor == r.data.length;
    }

    /// @notice Advances the cursor by `n` bytes without decoding them.
    function skip(Reader memory r, uint256 n) internal pure {
        _advance(r, n);
    }

    function readUint8(Reader memory r) internal pure returns (uint8) {
        return uint8(_readUint(r, 1));
    }

    function readUint16(Reader memory r) internal pure returns (uint16) {
        return uint16(_readUint(r, 2));
    }

    function readUint32(Reader memory r) internal pure returns (uint32) {
        return uint32(_readUint(r, 4));
    }

    function readUint256(Reader memory r) internal pure returns (uint256) {
        return _readUint(r, 32);
    }

    function readAddress(Reader memory r) internal pure returns (address) {
        return address(uint160(_readUint(r, 20)));
    }

    function readBytes32(Reader memory r) internal pure returns (bytes32) {
        uint256 start = _advance(r, 32);
        return LibLoad.word(r.data, start);
    }

    // ---------------------------------------------------------------------
    // Internal plumbing
    // ---------------------------------------------------------------------

    /// @dev Validates that `size` bytes are available, moves the cursor past
    ///      them and returns the offset where they begin.
    function _advance(Reader memory r, uint256 size) private pure returns (uint256 start) {
        start = r.cursor;
        r.cursor = LibBounds.end(start, size, r.data.length);
    }

    /// @dev Reads a big-endian unsigned integer of `size` bytes (1..32).
    function _readUint(Reader memory r, uint256 size) private pure returns (uint256) {
        uint256 start = _advance(r, size);
        return LibLoad.uintN(r.data, start, size);
    }
}
