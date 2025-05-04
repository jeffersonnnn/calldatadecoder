# calldatadecoder

A lightweight Solidity library (`PackedReader`) and helper contract (`CalldataDecoder`) for decoding tightly packed byte payloads into typed `uint`, `address`, and `bytes32` values on-chain. It provides bounds checking and requires no hand-written assembly in your contracts.

Packed payloads, such as those produced by `abi.encodePacked` or by off-chain batchers and oracles, are much smaller than standard ABI encoding. Smaller payloads mean cheaper calldata.

## Features

- **Cursor reader**: reads `uint8/16/32/256`, `address`, and `bytes32` values in sequence. Every read is bounds-checked.
- **Schema mode**: describes a payload layout as one byte per field. The full length is validated before any decoding happens.
- **Foundry tests**: fuzz tests check results against `abi.decode`, and benchmarks compare gas and calldata cost.

## Installation

Requires [Foundry](https://book.getfoundry.sh/getting-started/installation).

```bash
git clone <repo-url> calldatadecoder && cd calldatadecoder
forge install foundry-rs/forge-std --no-commit
forge build
```

## Usage

### Cursor reader

```solidity
import {PackedReader} from "src/PackedReader.sol";

contract Settlement {
    using PackedReader for PackedReader.Cursor;

    function settle(bytes calldata payload) external {
        PackedReader.Cursor memory c = PackedReader.from(payload);
        address maker  = c.readAddress();   // 20 bytes
        uint256 amount = c.readUint256();   // 32 bytes
        uint32 expiry  = c.readUint32();    //  4 bytes
        c.requireFullyConsumed();           // reject trailing bytes
        // ...
    }
}
```

### Schema mode

A schema is a `bytes` string with one `FieldType` per byte:

| Code | Type    | Size |
|------|---------|------|
| 0    | uint8   | 1    |
| 1    | uint16  | 2    |
| 2    | uint32  | 4    |
| 3    | uint256 | 32   |
| 4    | address | 20   |
| 5    | bytes32 | 32   |

```solidity
bytes memory schema = hex"040302"; // address, uint256, uint32
bytes32[] memory v = PackedReader.decodeWithSchema(payload, schema);
address maker = address(uint160(uint256(v[0])));
```

In the returned array, integer and address values are right-aligned, and `bytes32` values are returned unchanged.

## Testing

```bash
forge test                     # run unit and fuzz tests
forge test -vv --mt Gas        # print gas / calldata benchmarks
forge test --gas-report        # gas report for CalldataDecoder
```

## License

MIT
