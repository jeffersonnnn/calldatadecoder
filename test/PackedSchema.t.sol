// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {PackedSchema} from "../src/PackedSchema.sol";
import {FieldKind, FieldKindLib} from "../src/types/FieldKind.sol";

/// @dev External wrapper so reverts happen at a lower call depth than the test.
contract PackedSchemaHarness {
    function expectedLength(bytes memory schema) external pure returns (uint256) {
        return PackedSchema.expectedLength(schema);
    }

    function validate(bytes memory schema, bytes memory payload) external pure {
        PackedSchema.validate(schema, payload);
    }

    function decode(bytes memory schema, bytes memory payload) external pure returns (bytes32[] memory) {
        return PackedSchema.decode(schema, payload);
    }
}

contract PackedSchemaTest is Test {
    PackedSchemaHarness internal harness;

    function setUp() public {
        harness = new PackedSchemaHarness();
    }

    function _mixedSchema() internal pure returns (bytes memory) {
        return abi.encodePacked(
            uint8(FieldKind.Uint8),
            uint8(FieldKind.Uint16),
            uint8(FieldKind.Uint32),
            uint8(FieldKind.Address),
            uint8(FieldKind.Uint256),
            uint8(FieldKind.Bytes32)
        );
    }

    function test_expectedLength_sumsFieldWidths() public view {
        assertEq(harness.expectedLength(_mixedSchema()), 1 + 2 + 4 + 20 + 32 + 32);
    }

    function test_expectedLength_revertsOnEmptySchema() public {
        vm.expectRevert(PackedSchema.EmptySchema.selector);
        harness.expectedLength("");
    }

    function test_expectedLength_revertsOnUnknownKind() public {
        vm.expectRevert(abi.encodeWithSelector(FieldKindLib.UnknownFieldKind.selector, uint8(0xff)));
        harness.expectedLength(hex"ff");
    }

    function test_expectedLength_revertsWhenTooManyFields() public {
        bytes memory schema = new bytes(PackedSchema.MAX_FIELDS + 1);
        vm.expectRevert(
            abi.encodeWithSelector(
                PackedSchema.SchemaTooLong.selector, PackedSchema.MAX_FIELDS + 1, PackedSchema.MAX_FIELDS
            )
        );
        harness.expectedLength(schema);
    }

    function test_validate_revertsOnLengthMismatch() public {
        bytes memory schema = abi.encodePacked(uint8(FieldKind.Uint8), uint8(FieldKind.Uint16));
        vm.expectRevert(abi.encodeWithSelector(PackedSchema.LengthMismatch.selector, 3, 2));
        harness.validate(schema, hex"0102");
    }

    function testFuzz_decode_matchesAbiDecode(
        uint8 a,
        uint16 b,
        uint32 c,
        address d,
        uint256 e,
        bytes32 f
    ) public view {
        bytes memory packed = abi.encodePacked(a, b, c, d, e, f);
        bytes32[] memory values = harness.decode(_mixedSchema(), packed);

        (uint8 ra, uint16 rb, uint32 rc, address rd, uint256 re, bytes32 rf) = abi.decode(
            abi.encode(a, b, c, d, e, f), (uint8, uint16, uint32, address, uint256, bytes32)
        );

        assertEq(values.length, 6);
        assertEq(uint256(values[0]), uint256(ra));
        assertEq(uint256(values[1]), uint256(rb));
        assertEq(uint256(values[2]), uint256(rc));
        assertEq(address(uint160(uint256(values[3]))), rd);
        assertEq(uint256(values[4]), re);
        assertEq(values[5], rf);
    }

    function testFuzz_decode_rejectsWrongLength(bytes calldata payload) public {
        vm.assume(payload.length != 91);
        vm.expectRevert(
            abi.encodeWithSelector(PackedSchema.LengthMismatch.selector, 91, payload.length)
        );
        harness.decode(_mixedSchema(), payload);
    }
}
