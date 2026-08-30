// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {LibBounds} from "../src/libraries/LibBounds.sol";

/// @dev External wrapper so vm.expectRevert can observe library reverts.
contract LibBoundsHarness {
    function checkRange(uint256 offset, uint256 size, uint256 length) external pure returns (uint256) {
        return LibBounds.checkRange(offset, size, length);
    }

    function inRange(uint256 offset, uint256 size, uint256 length) external pure returns (bool) {
        return LibBounds.inRange(offset, size, length);
    }

    function remaining(uint256 offset, uint256 length) external pure returns (uint256) {
        return LibBounds.remaining(offset, length);
    }
}

contract LibBoundsTest is Test {
    LibBoundsHarness internal h;

    function setUp() public {
        h = new LibBoundsHarness();
    }

    function test_checkRange_exactFit() public view {
        assertEq(h.checkRange(0, 32, 32), 32);
        assertEq(h.checkRange(12, 20, 32), 32);
        assertEq(h.checkRange(32, 0, 32), 32);
    }

    function test_checkRange_revertsPastEnd() public {
        vm.expectRevert(abi.encodeWithSelector(LibBounds.OutOfBounds.selector, 13, 20, 32));
        h.checkRange(13, 20, 32);
    }

    function test_checkRange_revertsOffsetBeyondLength() public {
        vm.expectRevert(abi.encodeWithSelector(LibBounds.OutOfBounds.selector, 33, 0, 32));
        h.checkRange(33, 0, 32);
    }

    /// @dev Regression: offset + size used to wrap to a small value and pass.
    function test_checkRange_revertsOnWrappingSize() public {
        uint256 size = type(uint256).max;
        vm.expectRevert(abi.encodeWithSelector(LibBounds.OutOfBounds.selector, 1, size, 64));
        h.checkRange(1, size, 64);
    }

    /// @dev Regression: huge offset with small size used to wrap as well.
    function test_checkRange_revertsOnWrappingOffset() public {
        uint256 offset = type(uint256).max - 7;
        vm.expectRevert(abi.encodeWithSelector(LibBounds.OutOfBounds.selector, offset, 20, 64));
        h.checkRange(offset, 20, 64);
    }

    function test_remaining() public {
        assertEq(h.remaining(0, 40), 40);
        assertEq(h.remaining(40, 40), 0);
        vm.expectRevert(abi.encodeWithSelector(LibBounds.OutOfBounds.selector, 41, 0, 40));
        h.remaining(41, 40);
    }

    function testFuzz_inRangeMatchesWideArithmetic(uint256 offset, uint256 size, uint256 length) public view {
        // Reference computed without overflow: offset + size <= length
        bool expected = offset <= length && size <= length && offset <= length - size;
        assertEq(h.inRange(offset, size, length), expected);
    }

    function testFuzz_checkRangeAgreesWithInRange(uint256 offset, uint256 size, uint256 length) public {
        if (h.inRange(offset, size, length)) {
            uint256 end = h.checkRange(offset, size, length);
            assertEq(end, offset + size);
            assertLe(end, length);
        } else {
            vm.expectRevert(abi.encodeWithSelector(LibBounds.OutOfBounds.selector, offset, size, length));
            h.checkRange(offset, size, length);
        }
    }
}
