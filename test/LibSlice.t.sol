// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {LibSlice} from "../src/libraries/LibSlice.sol";

contract LibSliceHarness {
    function sliceMem(bytes memory data, uint256 offset, uint256 length)
        external
        pure
        returns (bytes memory)
    {
        return LibSlice.slice(data, offset, length);
    }

    function sliceCd(bytes calldata data, uint256 offset, uint256 length)
        external
        pure
        returns (bytes memory)
    {
        return LibSlice.sliceCalldata(data, offset, length);
    }

    function prefixedMem(bytes memory data, uint256 offset)
        external
        pure
        returns (bytes memory out, uint256 next)
    {
        return LibSlice.readPrefixed16(data, offset);
    }

    function prefixedCd(bytes calldata data, uint256 offset)
        external
        pure
        returns (bytes memory out, uint256 next)
    {
        (bytes calldata view_, uint256 n) = LibSlice.readPrefixed16Calldata(data, offset);
        return (view_, n);
    }
}

contract LibSliceTest is Test {
    LibSliceHarness internal h;

    function setUp() public {
        h = new LibSliceHarness();
    }

    function _reference(bytes memory data, uint256 offset, uint256 length)
        internal
        pure
        returns (bytes memory out)
    {
        out = new bytes(length);
        for (uint256 i; i < length; ++i) {
            out[i] = data[offset + i];
        }
    }

    function test_SliceMiddle() public view {
        bytes memory data = hex"00112233445566";
        assertEq(h.sliceMem(data, 2, 3), hex"223344");
        assertEq(h.sliceCd(data, 2, 3), hex"223344");
    }

    function test_SliceEmpty() public view {
        bytes memory data = hex"aabb";
        assertEq(h.sliceMem(data, 2, 0).length, 0);
        assertEq(h.sliceCd(data, 0, 0).length, 0);
    }

    function test_RevertWhen_SliceOutOfBounds() public {
        bytes memory data = hex"aabbcc";
        vm.expectRevert(abi.encodeWithSelector(LibSlice.SliceOutOfBounds.selector, 2, 2, 3));
        h.sliceMem(data, 2, 2);
        vm.expectRevert(abi.encodeWithSelector(LibSlice.SliceOutOfBounds.selector, 2, 2, 3));
        h.sliceCd(data, 2, 2);
    }

    function test_RevertWhen_OffsetOverflow() public {
        bytes memory data = hex"aabbcc";
        vm.expectRevert(
            abi.encodeWithSelector(LibSlice.SliceOutOfBounds.selector, type(uint256).max, 1, 3)
        );
        h.sliceMem(data, type(uint256).max, 1);
    }

    function test_ReadPrefixed16() public view {
        bytes memory data = abi.encodePacked(uint8(0xff), uint16(3), hex"deadbe", uint8(0x01));
        (bytes memory a, uint256 nextA) = h.prefixedMem(data, 1);
        (bytes memory b, uint256 nextB) = h.prefixedCd(data, 1);
        assertEq(a, hex"deadbe");
        assertEq(b, hex"deadbe");
        assertEq(nextA, 6);
        assertEq(nextB, 6);
    }

    function test_RevertWhen_PrefixExceedsData() public {
        bytes memory data = abi.encodePacked(uint16(10), hex"0102");
        vm.expectRevert(abi.encodeWithSelector(LibSlice.SliceOutOfBounds.selector, 2, 10, 4));
        h.prefixedMem(data, 0);
    }

    function testFuzz_SliceMatchesReference(bytes memory data, uint256 offset, uint256 length)
        public
        view
    {
        vm.assume(data.length > 0);
        offset = bound(offset, 0, data.length);
        length = bound(length, 0, data.length - offset);
        bytes memory expected = _reference(data, offset, length);
        assertEq(h.sliceMem(data, offset, length), expected);
        assertEq(h.sliceCd(data, offset, length), expected);
    }

    function testFuzz_PrefixedRoundTrip(bytes memory head, bytes memory body, bytes memory tail)
        public
        view
    {
        vm.assume(body.length <= type(uint16).max);
        bytes memory data = abi.encodePacked(head, uint16(body.length), body, tail);
        (bytes memory a, uint256 nextA) = h.prefixedMem(data, head.length);
        (bytes memory b, uint256 nextB) = h.prefixedCd(data, head.length);
        assertEq(a, body);
        assertEq(b, body);
        assertEq(nextA, head.length + 2 + body.length);
        assertEq(nextB, nextA);
    }
}
