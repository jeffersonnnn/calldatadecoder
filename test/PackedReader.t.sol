// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {PackedReader} from "../src/PackedReader.sol";
import {CalldataDecoder} from "../src/CalldataDecoder.sol";

contract PackedReaderTest is Test {
    using PackedReader for PackedReader.Cursor;

    struct Record {
        uint8 a;
        uint16 b;
        uint32 c;
        uint256 d;
        address e;
        bytes32 f;
    }

    // uint8, uint16, uint32, uint256, address, bytes32
    bytes internal constant RECORD_SCHEMA = hex"000102030405";
    uint256 internal constant RECORD_LENGTH = 1 + 2 + 4 + 32 + 20 + 32;

    CalldataDecoder internal decoder;

    function setUp() public {
        decoder = new CalldataDecoder();
    }

    // ------------------------------------------------------------------
    // Helpers
    // ------------------------------------------------------------------

    function _pack(Record memory r) internal pure returns (bytes memory) {
        return abi.encodePacked(r.a, r.b, r.c, r.d, r.e, r.f);
    }

    function _readPacked(bytes memory data) internal pure returns (Record memory r) {
        PackedReader.Cursor memory cur = PackedReader.from(data);
        r.a = cur.readUint8();
        r.b = cur.readUint16();
        r.c = cur.readUint32();
        r.d = cur.readUint256();
        r.e = cur.readAddress();
        r.f = cur.readBytes32();
        cur.requireFullyConsumed();
    }

    function _assertEq(Record memory x, Record memory y) internal pure {
        assertEq(x.a, y.a, "uint8");
        assertEq(x.b, y.b, "uint16");
        assertEq(x.c, y.c, "uint32");
        assertEq(x.d, y.d, "uint256");
        assertEq(x.e, y.e, "address");
        assertEq(x.f, y.f, "bytes32");
    }

    /// @dev Intrinsic calldata cost per EIP-2028: 4 gas per zero byte, 16 per non-zero byte.
    function _calldataCost(bytes memory data) internal pure returns (uint256 cost) {
        for (uint256 i; i < data.length; ++i) {
            cost += data[i] == 0 ? 4 : 16;
        }
    }

    // ------------------------------------------------------------------
    // Fuzz: equivalence with abi.decode
    // ------------------------------------------------------------------

    function testFuzz_CursorMatchesAbiDecode(
        uint8 a,
        uint16 b,
        uint32 c,
        uint256 d,
        address e,
        bytes32 f
    ) public pure {
        Record memory input = Record(a, b, c, d, e, f);

        Record memory fromPacked = _readPacked(_pack(input));
        Record memory fromAbi = abi.decode(abi.encode(input), (Record));

        _assertEq(fromPacked, fromAbi);
        _assertEq(fromPacked, input);
    }

    function testFuzz_SchemaDecodeMatchesCursor(
        uint8 a,
        uint16 b,
        uint32 c,
        uint256 d,
        address e,
        bytes32 f
    ) public view {
        bytes memory packed = _pack(Record(a, b, c, d, e, f));
        bytes32[] memory v = decoder.decode(packed, RECORD_SCHEMA);

        assertEq(v.length, 6);
        assertEq(uint256(v[0]), a);
        assertEq(uint256(v[1]), b);
        assertEq(uint256(v[2]), c);
        assertEq(uint256(v[3]), d);
        assertEq(address(uint160(uint256(v[4]))), e);
        assertEq(v[5], f);
    }

    function testFuzz_OrderMatchesAbiDecode(
        address maker,
        uint256 amount,
        uint32 expiry,
        uint16 feeBps,
        bytes32 salt
    ) public view {
        bytes memory packed = abi.encodePacked(maker, amount, expiry, feeBps, salt);
        bytes memory standard = abi.encode(maker, amount, expiry, feeBps, salt);

        (address m1, uint256 a1, uint32 x1, uint16 f1, bytes32 s1) = decoder.decodeOrder(packed);
        (address m2, uint256 a2, uint32 x2, uint16 f2, bytes32 s2) = decoder.decodeOrderAbi(standard);

        assertEq(m1, m2);
        assertEq(a1, a2);
        assertEq(x1, x2);
        assertEq(f1, f2);
        assertEq(s1, s2);
    }

    // ------------------------------------------------------------------
    // Bounds checking & schema validation
    // ------------------------------------------------------------------

    function testFuzz_RevertsOnTruncatedPayload(uint256 cut) public {
        bytes memory packed = abi.encodePacked(
            address(0xBEEF), uint256(1e18), uint32(1), uint16(30), bytes32("salt")
        );
        cut = bound(cut, 0, packed.length - 1);
        bytes memory truncated = new bytes(cut);
        for (uint256 i; i < cut; ++i) truncated[i] = packed[i];

        vm.expectRevert();
        decoder.decodeOrder(truncated);
    }

    function test_RevertsWithOutOfBoundsDetails() public {
        // 89 bytes: the final bytes32 read starts at offset 58 and needs 32 bytes.
        bytes memory payload = new bytes(89);
        vm.expectRevert(abi.encodeWithSelector(PackedReader.OutOfBounds.selector, 58, 32, 89));
        decoder.decodeOrder(payload);
    }

    function test_RevertsOnTrailingBytes() public {
        bytes memory payload = new bytes(91);
        vm.expectRevert(abi.encodeWithSelector(PackedReader.TrailingBytes.selector, 1));
        decoder.decodeOrder(payload);
    }

    function test_SchemaLength() public view {
        assertEq(decoder.schemaLength(RECORD_SCHEMA), RECORD_LENGTH);
        assertEq(decoder.schemaLength(decoder.ORDER_SCHEMA()), decoder.ORDER_LENGTH());
    }

    function testFuzz_SchemaRejectsWrongLength(uint256 len) public {
        len = bound(len, 0, 512);
        vm.assume(len != RECORD_LENGTH);
        vm.expectRevert(
            abi.encodeWithSelector(
                PackedReader.SchemaLengthMismatch.selector, RECORD_LENGTH, len
            )
        );
        decoder.validate(new bytes(len), RECORD_SCHEMA);
    }

    function test_SchemaRejectsUnknownFieldType() public {
        vm.expectRevert(abi.encodeWithSelector(PackedReader.InvalidFieldType.selector, 6));
        decoder.schemaLength(hex"0306");
    }

    // ------------------------------------------------------------------
    // Gas benchmarks (run with: forge test -vv --mt Gas)
    // ------------------------------------------------------------------

    function test_GasComparison() public {
        address maker = address(0xA11CE);
        uint256 amount = 123_456e18;
        uint32 expiry = 1_900_000_000;
        uint16 feeBps = 25;
        bytes32 salt = keccak256("salt");

        bytes memory packed = abi.encodePacked(maker, amount, expiry, feeBps, salt);
        bytes memory standard = abi.encode(maker, amount, expiry, feeBps, salt);

        uint256 g = gasleft();
        decoder.decodeOrder(packed);
        uint256 packedExec = g - gasleft();

        g = gasleft();
        decoder.decodeOrderAbi(standard);
        uint256 abiExec = g - gasleft();

        uint256 packedCalldata = _calldataCost(packed);
        uint256 abiCalldata = _calldataCost(standard);

        emit log_named_uint("packed payload bytes", packed.length);
        emit log_named_uint("abi payload bytes   ", standard.length);
        emit log_named_uint("packed calldata gas ", packedCalldata);
        emit log_named_uint("abi calldata gas    ", abiCalldata);
        emit log_named_uint("packed exec gas     ", packedExec);
        emit log_named_uint("abi exec gas        ", abiExec);

        assertLt(packed.length, standard.length, "packed payload should be smaller");
        assertLt(packedCalldata, abiCalldata, "packed calldata should be cheaper");
    }
}
