// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {FieldKind} from "../types/FieldKind.sol";

/// @title ICalldataDecoder
/// @notice External surface of the helper contract that decodes packed
///         calldata blobs into typed values. Integrators and tests should
///         depend on this interface rather than the concrete contract.
interface ICalldataDecoder {
    /// @notice Reads a uint8 located at `offset` within `data`.
    function readUint8(bytes calldata data, uint256 offset) external pure returns (uint8);

    /// @notice Reads a big-endian uint16 located at `offset` within `data`.
    function readUint16(bytes calldata data, uint256 offset) external pure returns (uint16);

    /// @notice Reads a big-endian uint32 located at `offset` within `data`.
    function readUint32(bytes calldata data, uint256 offset) external pure returns (uint32);

    /// @notice Reads a big-endian uint256 located at `offset` within `data`.
    function readUint256(bytes calldata data, uint256 offset) external pure returns (uint256);

    /// @notice Reads a 20-byte address located at `offset` within `data`.
    function readAddress(bytes calldata data, uint256 offset) external pure returns (address);

    /// @notice Reads a bytes32 located at `offset` within `data`.
    function readBytes32(bytes calldata data, uint256 offset) external pure returns (bytes32);

    /// @notice Validates `data` against the layout described by `kinds` and
    ///         decodes every field in order.
    /// @dev Each value is returned right-aligned in a bytes32 word, except for
    ///      Bytes32 fields which occupy the full word as-is.
    /// @param data The tightly packed payload.
    /// @param kinds The expected sequence of field kinds.
    /// @return values One word per field, in schema order.
    function decodeWithSchema(bytes calldata data, FieldKind[] calldata kinds)
        external
        pure
        returns (bytes32[] memory values);

    /// @notice Returns the exact payload length required by `kinds`.
    function expectedLength(FieldKind[] calldata kinds) external pure returns (uint256);
}
