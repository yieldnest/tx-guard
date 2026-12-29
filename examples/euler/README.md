# Euler EVK · 14 days without liquidation

Experimental fixed borrow rate model for a dedicated EVK vault. After 1,209,600 uninterrupted seconds without a successful liquidation call, anyone can submit a proof to set the borrow rate to zero. The next liquidation restores the configured base rate and starts a new window. No keeper means no reduction.

## How the observation works

The [EVK operation hook](https://github.com/euler-xyz/euler-vault-kit/blob/master/src/EVault/shared/Base.sol) updates `quietSince` in the same transaction as liquidation. A revert rolls it back. This counts even successful zero-value liquidation calls. Observation begins at `start()` and provides no retroactive coverage.

The guest checks elapsed time. The contract binds its journal to the live timer, chain, vault, model, observation timestamp and zero rate. A later liquidation invalidates an outstanding proof. The contract also enforces the time boundary directly. For this simple rule Solidity alone suffices. The sample demonstrates the interface for richer policies.

## Local walkthrough

Run `forge test` from the repository root. Solidity tests use a mock verifier. With stable Rust and [rzup](https://github.com/risc0/risc0) installed, run the following in this directory.


```sh
rzup install rust 1.97.0
rzup install r0vm 3.2.0
cargo test --locked
cargo run --locked
vault=0x1111111111111111111111111111111111111111
model=0x2222222222222222222222222222222222222222
cargo run --locked -- local 1 "$vault" "$model" 100 1209700
```

The first invocation prints the compiled guest image ID. The second generates and verifies a local composite receipt with synthetic inputs. Use `execute` for execution only. Use `prove` for a router-compatible Groth16 seal with a configured prover (local CPU wrapping requires Docker). The journal is exactly 120 bytes, packed in big-endian order.

## Integration on a test vault

1. Deploy [EulerQuietRate](../../test/examples/euler/EulerQuietRate.sol) with the EVK vault, a trusted [RISC Zero verifier](https://github.com/risc0/risc0-ethereum/blob/main/contracts/src/IRiscZeroVerifier.sol) compatible with the guest SDK, the reviewed image ID and a positive fixed per-second rate scaled by 1e27.
2. The [vault governor](https://github.com/euler-xyz/euler-vault-kit/blob/master/src/EVault/modules/Governance.sol) installs this instance as both interest rate model and sole hook for OP_LIQUIDATE (2048). Call `start()` once. This replaces existing hook and rate logic. Use a dedicated test market.
3. Read chain ID, vault and model addresses, model.quietSince() and latest block timestamp. Supply those five values in that order to `cargo run --locked -- prove`. Submit the printed `asOf` and `seal` to `applyProof(uint64,bytes)`. It calls vault.touch() to request a rate refresh.

**Trust boundary.** Governance must keep the hook installed continuously. The contract checks current configuration but cannot detect removal and reinstallation between checks. After any monitoring gap, use a fresh instance and wait another 14 days. Absence of liquidation alone says little about solvency or liquidity. Review those risks separately before considering a real rate change.
