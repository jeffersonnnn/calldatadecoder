// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {LibBounds} from "../src/libraries/LibBounds.sol";
import {LibLoad} from "../src/libraries/LibLoad.sol";

/// @dev External wrapper so internal library reverts can be observed with expectRevert.
contract LibBoundsHarness {
    function requireReadable(uint256 offset, uint256 size, uint256 length) external pure returns (uint256) {
        return LibBounds.requireReadable(offset, size, length);
    }

    function requireWidth(uint256 width) external pure {
        LibBounds.requireWidth(width);
    }
}

contract LibrariesTest is Test {
    LibBoundsHarness internal harness;

    function setUp() public {
        harness = new LibBoundsHarness();
    }

    function test_requireReadable_returnsEnd() public view {
        assertEq(harness.requireReadable(4, 8, 12), 12);
    }

    function test_requireReadable_revertsPastEnd() public {
        vm.expectRevert(abi.encodeWithSelector(LibBounds.ReadOutOfBounds.selector, 5, 8, 12));
        harness.requireReadable(5, 8, 12);
    }

    function test_requireReadable_revertsOnOverflow() public {
        vm.expectRevert(
            abi.encodeWithSelector(LibBounds.ReadOutOfBounds.selector, type(uint256).max, 2, 10)
        );
        harness.requireReadable(type(uint256).max, 2, 10);
    }

    function test_requireWidth_rejectsZeroAndOversized() public {
        vm.expectRevert(abi.encodeWithSelector(LibBounds.InvalidWidth.selector, 0));
        harness.requireWidth(0);
        vm.expectRevert(abi.encodeWithSelector(LibBounds.InvalidWidth.selector, 33));
        harness.requireWidth(33);
    }

    function test_remaining() public pure {
        assertEq(LibBounds.remaining(3, 10), 7);
        assertEq(LibBounds.remaining(10, 10), 0);
        assertEq(LibBounds.remaining(11, 10), 0);
    }

    function testFuzz_loadUintN_uint16(uint16 x) public pure {
        bytes memory data = abi.encodePacked(bytes1(0xaa), x, bytes1(0xbb));
        assertEq(LibLoad.loadUintN(data, 1, 2), uint256(x));
    }

    function testFuzz_loadUintN_uint32(uint32 x) public pure {
        bytes memory data = abi.encodePacked(uint8(7), x);
        assertEq(LibLoad.loadUintN(data, 1, 4), uint256(x));
    }

    function testFuzz_loadUintN_fullWord(uint256 x) public pure {
        bytes memory data = abi.encodePacked(x);
        assertEq(LibLoad.loadUintN(data, 0, 32), x);
    }

    function testFuzz_loadAddress(address a, uint8 prefix) public pure {
        bytes memory data = abi.encodePacked(prefix, a);
        assertEq(LibLoad.loadAddress(data, 1), a);
    }

    function testFuzz_loadWord(bytes32 w) public pure {
        bytes memory data = abi.encodePacked(uint16(0xbeef), w);
        assertEq(LibLoad.loadWord(data, 2), w);
    }
}
