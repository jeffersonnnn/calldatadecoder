// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {LibBounds} from "../src/libraries/LibBounds.sol";

/// @dev External wrapper so reverts from internal library calls occur one call frame deeper,
///      which `vm.expectRevert` requires.
contract LibBoundsHarness {
    function checkRead(uint256 offset, uint256 size, uint256 length) external pure {
        LibBounds.checkRead(offset, size, length);
    }

    function end(uint256 offset, uint256 size, uint256 length) external pure returns (uint256) {
        return LibBounds.end(offset, size, length);
    }

    function checkExactLength(uint256 expected, uint256 actual) external pure {
        LibBounds.checkExactLength(expected, actual);
    }
}

contract LibBoundsTest is Test {
    LibBoundsHarness internal harness;

    function setUp() public {
        harness = new LibBoundsHarness();
    }

    function test_inBounds_exactFit() public pure {
        assertTrue(LibBounds.inBounds(0, 32, 32));
        assertTrue(LibBounds.inBounds(12, 20, 32));
        assertTrue(LibBounds.inBounds(32, 0, 32));
    }

    function test_inBounds_oneBytePastEnd() public pure {
        assertFalse(LibBounds.inBounds(13, 20, 32));
        assertFalse(LibBounds.inBounds(0, 33, 32));
        assertFalse(LibBounds.inBounds(33, 0, 32));
    }

    function test_end_returnsNextOffset() public view {
        assertEq(harness.end(4, 20, 64), 24);
        assertEq(harness.end(0, 0, 0), 0);
    }

    /// @notice Regression: an offset near type(uint256).max used to wrap `offset + size`
    ///         to a small value and slip through the bounds check.
    function test_checkRead_revertsOnOverflowingOffset() public {
        uint256 offset = type(uint256).max - 1;
        uint256 size = 32;
        uint256 length = 64;

        vm.expectRevert(abi.encodeWithSelector(LibBounds.OutOfBounds.selector, offset, size, length));
        harness.checkRead(offset, size, length);
    }

    function test_end_revertsOnOverflowingOffset() public {
        uint256 offset = type(uint256).max;
        uint256 size = 1;
        uint256 length = 0;

        vm.expectRevert(abi.encodeWithSelector(LibBounds.OutOfBounds.selector, offset, size, length));
        harness.end(offset, size, length);
    }

    function test_checkRead_revertsOnHugeSize() public {
        vm.expectRevert(
            abi.encodeWithSelector(LibBounds.OutOfBounds.selector, uint256(0), type(uint256).max, uint256(32))
        );
        harness.checkRead(0, type(uint256).max, 32);
    }

    function test_remaining() public pure {
        assertEq(LibBounds.remaining(0, 32), 32);
        assertEq(LibBounds.remaining(31, 32), 1);
        assertEq(LibBounds.remaining(32, 32), 0);
        assertEq(LibBounds.remaining(type(uint256).max, 32), 0);
    }

    function test_checkExactLength_reverts() public {
        vm.expectRevert(abi.encodeWithSelector(LibBounds.LengthMismatch.selector, uint256(53), uint256(52)));
        harness.checkExactLength(53, 52);
    }

    /// @notice The library must agree with a reference computed in full 512-bit-safe form.
    function testFuzz_inBounds_matchesReference(uint256 offset, uint256 size, uint256 length) public pure {
        bool expected;
        if (size <= length) {
            expected = offset <= length - size;
        }
        assertEq(LibBounds.inBounds(offset, size, length), expected);
    }

    function testFuzz_end_neverExceedsLength(uint256 offset, uint256 size, uint256 length) public view {
        vm.assume(LibBounds.inBounds(offset, size, length));
        uint256 next = harness.end(offset, size, length);
        assertLe(next, length);
        assertEq(next - offset, size);
    }

    function testFuzz_checkRead_revertsWhenOutOfBounds(uint256 offset, uint256 size, uint256 length) public {
        vm.assume(!LibBounds.inBounds(offset, size, length));
        vm.expectRevert(abi.encodeWithSelector(LibBounds.OutOfBounds.selector, offset, size, length));
        harness.checkRead(offset, size, length);
    }
}
