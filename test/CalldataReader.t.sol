// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {CalldataReader} from "../src/libraries/CalldataReader.sol";

contract CalldataReaderHarness {
    using CalldataReader for CalldataReader.CdCursor;

    function decodeAll(bytes calldata data)
        external
        pure
        returns (uint8 a, uint16 b, uint32 c, address d, bytes32 e, uint256 f)
    {
        CalldataReader.CdCursor memory cur = CalldataReader.cursor(data);
        a = cur.readUint8();
        b = cur.readUint16();
        c = cur.readUint32();
        d = cur.readAddress();
        e = cur.readBytes32();
        f = cur.readUint256();
        cur.expectEnd();
    }

    function readUint32(bytes calldata data) external pure returns (uint32) {
        CalldataReader.CdCursor memory cur = CalldataReader.cursor(data);
        return cur.readUint32();
    }

    function readPrefixedBytes(bytes calldata data) external pure returns (bytes memory body, uint256 rest) {
        CalldataReader.CdCursor memory cur = CalldataReader.cursor(data);
        uint16 len = cur.readUint16();
        body = cur.readBytes(len);
        rest = cur.remaining();
    }

    function strictUint8(bytes calldata data) external pure returns (uint8 v) {
        CalldataReader.CdCursor memory cur = CalldataReader.cursor(data);
        v = cur.readUint8();
        cur.expectEnd();
    }
}

contract CalldataReaderTest is Test {
    CalldataReaderHarness internal harness;

    function setUp() public {
        harness = new CalldataReaderHarness();
    }

    function test_decodeAll_knownValues() public view {
        bytes memory payload = abi.encodePacked(
            uint8(0xAB),
            uint16(0x1234),
            uint32(0xDEADBEEF),
            address(0x00000000000000000000000000000000000000FF),
            bytes32(uint256(0x42)),
            uint256(type(uint256).max)
        );
        assertEq(payload.length, 1 + 2 + 4 + 20 + 32 + 32);

        (uint8 a, uint16 b, uint32 c, address d, bytes32 e, uint256 f) = harness.decodeAll(payload);
        assertEq(a, 0xAB);
        assertEq(b, 0x1234);
        assertEq(c, 0xDEADBEEF);
        assertEq(d, address(0xFF));
        assertEq(e, bytes32(uint256(0x42)));
        assertEq(f, type(uint256).max);
    }

    function testFuzz_decodeAll_roundTrip(uint8 a, uint16 b, uint32 c, address d, bytes32 e, uint256 f)
        public
        view
    {
        bytes memory payload = abi.encodePacked(a, b, c, d, e, f);
        (uint8 a2, uint16 b2, uint32 c2, address d2, bytes32 e2, uint256 f2) = harness.decodeAll(payload);
        assertEq(a2, a);
        assertEq(b2, b);
        assertEq(c2, c);
        assertEq(d2, d);
        assertEq(e2, e);
        assertEq(f2, f);
    }

    function test_readUint32_revertsWhenShort() public {
        bytes memory payload = hex"010203";
        vm.expectRevert(
            abi.encodeWithSelector(CalldataReader.CalldataReaderOutOfBounds.selector, uint256(0), uint256(4), uint256(3))
        );
        harness.readUint32(payload);
    }

    function test_readUint32_ignoresTrailingCalldata() public view {
        // The slice ends at 4 bytes. The ABI padding after it in the calldata
        // must not be read.
        bytes memory payload = hex"CAFEBABE";
        assertEq(harness.readUint32(payload), 0xCAFEBABE);
    }

    function testFuzz_readPrefixedBytes(bytes calldata body, bytes calldata tail) public view {
        vm.assume(body.length <= type(uint16).max);
        bytes memory payload = abi.encodePacked(uint16(body.length), body, tail);
        (bytes memory out, uint256 rest) = harness.readPrefixedBytes(payload);
        assertEq(out, body);
        assertEq(rest, tail.length);
    }

    function test_readPrefixedBytes_revertsOnOverlongLength() public {
        bytes memory payload = abi.encodePacked(uint16(10), hex"0102");
        vm.expectRevert(
            abi.encodeWithSelector(CalldataReader.CalldataReaderOutOfBounds.selector, uint256(2), uint256(10), uint256(4))
        );
        harness.readPrefixedBytes(payload);
    }

    function test_expectEnd_revertsWithLeftover() public {
        bytes memory payload = hex"010203";
        vm.expectRevert(abi.encodeWithSelector(CalldataReader.CalldataReaderNotExhausted.selector, uint256(2)));
        harness.strictUint8(payload);
    }

    function test_expectEnd_passesWhenExhausted() public view {
        assertEq(harness.strictUint8(hex"7F"), 0x7F);
    }
}
