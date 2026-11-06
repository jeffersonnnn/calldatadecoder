// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {DecoderErrors} from "../errors/DecoderErrors.sol";

/// @title LibBounds
/// @notice Overflow-safe range checks shared by every reader in the package.
/// @dev All helpers are written so that `offset + size` is never computed
///      before it is proven not to exceed `length`, which removes any
///      possibility of wrap-around on attacker-controlled offsets.
library LibBounds {
    /// @notice Returns true when `[offset, offset + size)` lies within `[0, length)`.
    function fits(uint256 offset, uint256 size, uint256 length) internal pure returns (bool ok) {
        unchecked {
            ok = offset <= length && size <= length - offset;
        }
    }

    /// @notice Reverts with `OutOfBounds` if the requested range does not fit.
    function check(uint256 offset, uint256 size, uint256 length) internal pure {
        if (!fits(offset, size, length)) {
            revert DecoderErrors.OutOfBounds(offset, size, length);
        }
    }

    /// @notice Validates the range and returns its exclusive end offset.
    /// @dev Convenience wrapper used by cursor-based readers to advance
    ///      their position in a single call.
    function end(uint256 offset, uint256 size, uint256 length) internal pure returns (uint256) {
        check(offset, size, length);
        unchecked {
            return offset + size;
        }
    }
}
