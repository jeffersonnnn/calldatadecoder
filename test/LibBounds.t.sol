// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {LibBounds} from "../src/libraries/LibBounds.sol";
import {OutOfBounds, CursorOverflow} from "../src/errors/DecoderErrors.sol";

/// @dev External wrapper so reverts happen in a separate call frame for vm.expectRevert.
contract LibBoundsHarness {
    function check(uint256 length, uint256 offset, uint256 size) external pure {
        LibBounds.check(length, offset, size);
    }

    function inBounds(uint256 length, uint256 offset, uint256 size) external pure returns (bool) {
        return LibBounds.inBounds(length, offset, size);
    }

    function advance(uint256 offset, uint256 size) external pure returns (uint256) {
        return LibBounds.advance(offset, size);
    }
}

contract LibBoundsTest is Test {
    LibBoundsHarness internal harness;

    function setUp() public {
        harness = new LibBoundsHarness();
    }

    function test_check_exactFit() public view {
        harness.check(32, 0, 32);
        harness.check(32, 31, 1);
        harness.check(32, 32, 0);
    }

    function test_check_revertsOnePastEnd() public {
        vm.expectRevert(abi.encodeWithSelector(OutOfBounds.selector, uint256(31), uint256(2), uint256(32)));
        harness.check(32, 31, 2);
    }

    /// @dev Regression: offset + size previously wrapped to 1 and passed the check.
    function test_check_revertsWhenSumWraps() public {
        uint256 offset = type(uint256).max;
        vm.expectRevert(abi.encodeWithSelector(OutOfBounds.selector, offset, uint256(2), uint256(10)));
        harness.check(10, offset, 2);
    }

    /// @dev Regression: huge size with small offset must not wrap either.
    function test_check_revertsWhenSizeWraps() public {
        uint256 size = type(uint256).max;
        vm.expectRevert(abi.encodeWithSelector(OutOfBounds.selector, uint256(5), size, uint256(10)));
        harness.check(10, 5, size);
    }

    function test_advance_revertsOnOverflow() public {
        vm.expectRevert(abi.encodeWithSelector(CursorOverflow.selector, type(uint256).max, uint256(1)));
        harness.advance(type(uint256).max, 1);
    }

    function testFuzz_inBounds_matchesReference(uint256 length, uint256 offset, uint256 size) public view {
        bool expected;
        if (offset <= length) {
            expected = size <= length - offset;
        }
        assertEq(harness.inBounds(length, offset, size), expected);
    }

    function testFuzz_check_agreesWithInBounds(uint64 length, uint256 offset, uint256 size) public {
        bool ok = harness.inBounds(length, offset, size);
        if (!ok) {
            vm.expectRevert(abi.encodeWithSelector(OutOfBounds.selector, offset, size, uint256(length)));
        }
        harness.check(length, offset, size);
    }
}
