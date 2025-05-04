// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {PackedReader} from "./PackedReader.sol";

/// @title CalldataDecoder
/// @notice Helper contract that exposes PackedReader through external functions,
///         plus an example fixed-layout decoder for a packed order payload.
contract CalldataDecoder {
    using PackedReader for PackedReader.Cursor;

    /// @notice Packed order layout: maker(20) | amount(32) | expiry(4) | feeBps(2) | salt(32)
    uint256 public constant ORDER_LENGTH = 90;

    /// @notice Schema descriptor matching the order layout.
    bytes public constant ORDER_SCHEMA = hex"0403020105";

    /// @notice Returns the payload length that `schema` describes.
    function schemaLength(bytes calldata schema) external pure returns (uint256) {
        return PackedReader.schemaLength(schema);
    }

    /// @notice Reverts unless `payload` matches `schema`; returns the payload length on success.
    function validate(bytes calldata payload, bytes calldata schema) external pure returns (uint256) {
        PackedReader.validate(payload, schema);
        return payload.length;
    }

    /// @notice Generic decoder that returns one bytes32 per schema field.
    function decode(bytes calldata payload, bytes calldata schema)
        external
        pure
        returns (bytes32[] memory)
    {
        return PackedReader.decodeWithSchema(payload, schema);
    }

    /// @notice Decodes a packed order with the cursor reader.
    function decodeOrder(bytes calldata payload)
        external
        pure
        returns (address maker, uint256 amount, uint32 expiry, uint16 feeBps, bytes32 salt)
    {
        PackedReader.Cursor memory c = PackedReader.from(payload);
        maker = c.readAddress();
        amount = c.readUint256();
        expiry = c.readUint32();
        feeBps = c.readUint16();
        salt = c.readBytes32();
        c.requireFullyConsumed();
    }

    /// @notice The same order, decoded from standard ABI encoding. Used for benchmarking.
    function decodeOrderAbi(bytes calldata payload)
        external
        pure
        returns (address maker, uint256 amount, uint32 expiry, uint16 feeBps, bytes32 salt)
    {
        (maker, amount, expiry, feeBps, salt) =
            abi.decode(payload, (address, uint256, uint32, uint16, bytes32));
    }
}
