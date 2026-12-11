# calldatadecoder

A lightweight Solidity library and helper contract that parses **packed** calldata blobs
(`abi.encodePacked`-style, no padding) into typed fields on-chain.

Packed payloads are significantly smaller than standard ABI encoding, which lowers calldata
cost on L1 and L2s. This project provides the tooling to read them back safely.

## Features

- **Cursor-based reader** - sequentially extracts `uint8`, `uint16`, `uint32`, `uint256`,
  `address` and `bytes32` values with bounds checking on every read.
- **Schema descriptor mode** - describe the expected layout once, validate the total payload
  length up front, then decode without per-field length surprises.
- **Calldata and memory variants** - `CalldataReader` works directly on `bytes calldata`
  without copying, `PackedReader` works on `bytes memory`.
- **Typed errors** - all failures revert with custom errors defined in
  `src/errors/DecoderErrors.sol`.
- **Tested against `abi.decode`** - fuzz tests confirm that decoded values match the
  reference encoder for arbitrary inputs.

## Layout

```
src/
  CalldataDecoder.sol          helper contract exposing decode entry points
  PackedReader.sol             memory cursor reader
  PackedSchema.sol             schema descriptor + length validation
  errors/DecoderErrors.sol     shared custom errors
  interfaces/ICalldataDecoder.sol
  libraries/
    CalldataReader.sol         zero-copy calldata cursor reader
    LibBounds.sol              bounds / overflow checks
    LibLoad.sol                low-level assembly loads
    LibSlice.sol               sub-range slicing helpers
  types/FieldKind.sol          enum of supported field kinds
test/
  utils/PackedBuilder.sol      helper for building packed fixtures
  *.t.sol                      unit, fuzz and gas tests
```

## Installation

```bash
forge install <your-org>/calldatadecoder
```

Then add a remapping:

```
calldatadecoder/=lib/calldatadecoder/src/
```

## Usage

### Cursor reader

```solidity
import {PackedReader} from "calldatadecoder/PackedReader.sol";

function handle(bytes memory payload) external {
    PackedReader.Reader memory r = PackedReader.init(payload);

    uint8 action = r.readUint8();
    address target = r.readAddress();
    uint256 amount = r.readUint256();

    // Reverts if trailing bytes remain
    r.assertConsumed();
}
```

Each read advances the cursor by the exact width of the type (1, 2, 4, 20 or 32 bytes).
Reading past the end of the buffer reverts with `OutOfBounds`.

### Schema mode

When the layout is fixed, validate it once before decoding:

```solidity
import {PackedSchema} from "calldatadecoder/PackedSchema.sol";
import {FieldKind} from "calldatadecoder/types/FieldKind.sol";

FieldKind[] memory schema = new FieldKind[](3);
schema[0] = FieldKind.Uint8;
schema[1] = FieldKind.Address;
schema[2] = FieldKind.Uint256;

// Reverts with LengthMismatch if payload.length != 53
PackedSchema.validate(schema, payload);
```

### Calldata (zero-copy)

For external functions receiving `bytes calldata`, prefer `CalldataReader` to avoid copying
the payload into memory.

## Security notes

- Packed encoding is **not self-describing**. Both sides must agree on the layout; use
  schema mode whenever the format is fixed.
- Dynamic types (strings, arrays) are intentionally unsupported in the cursor API. Use
  `LibSlice` with an explicit length prefix if you need them.
- The library has not been audited. Review before using in production.

## Development

```bash
forge build
forge test                     # default profile, 512 fuzz runs
FOUNDRY_PROFILE=ci forge test  # 10k fuzz runs
forge test --gas-report        # compare against abi.decode baselines
forge fmt                      # format sources
```

## License

MIT
