### Research objective — Tx Guard

Design a highly expressive, composable transaction authorization framework for DeFi vaults that minimizes the need for new Solidity code and audits when introducing strategies or protocol integrations.

The goal is to support **95–98% of common portfolio management workflows through configurable, reusable validation primitives**, with custom validators for exceptional cases.

Research how existing protocols authorize transactions, constrain execution, enforce financial invariants and balance flexibility against security and audit complexity.

### Existing approaches to evaluate

- **[Veda](https://github.com/Veda-Labs/boring-vault)** — Merkle permissions and calldata decoders. [Manager](https://github.com/Veda-Labs/boring-vault/blob/main/src/base/Roles/ManagerWithMerkleVerification.sol) · [Decoders](https://github.com/Veda-Labs/boring-vault/tree/main/src/base/DecodersAndSanitizers)
- **[Mellow](https://github.com/mellow-finance/flexible-vaults)** — Bitmask matching and parameterized custom verifiers. [Verifier](https://github.com/mellow-finance/flexible-vaults/blob/main/src/permissions/Verifier.sol) · [BitmaskVerifier](https://github.com/mellow-finance/flexible-vaults/blob/main/src/permissions/BitmaskVerifier.sol)
- **[IPOR](https://github.com/IPOR-Labs/ipor-fusion)** — Privileged Solidity fuses with embedded validation. [PlasmaVault](https://github.com/IPOR-Labs/ipor-fusion/blob/main/contracts/vaults/PlasmaVault.sol) · [Fuses](https://github.com/IPOR-Labs/ipor-fusion/tree/main/contracts/fuses)
- **[Makina](https://github.com/MakinaHQ/makina-core)** — Merkle-approved Weiroll execution scripts and accounting. [Caliber](https://github.com/MakinaHQ/makina-core/blob/main/src/caliber/Caliber.sol) · [Instruction examples](https://github.com/MakinaHQ/makina-core/blob/main/test/utils/InstructionHelper.sol)
- **[Zodiac Roles](https://github.com/gnosisguild/zodiac-modifier-roles)** — Composable permission predicates and allowances. [Authorization](https://github.com/gnosisguild/zodiac-modifier-roles/blob/675bf08cc1c8a79c3bad4d5f4b09271edf90f001/packages/evm/contracts/core/Authorization.sol) · [Operators](https://github.com/gnosisguild/zodiac-modifier-roles/blob/675bf08cc1c8a79c3bad4d5f4b09271edf90f001/packages/evm/contracts/types/Operator.sol)
- **[Enzyme](https://github.com/enzymefinance/protocol)** — Integration adapters and settlement policies. [IntegrationManager](https://github.com/enzymefinance/protocol/blob/7200e4d3cb76603af2e52aca97f15088853af532/contracts/release/extensions/integration-manager/IntegrationManager.sol) · [PolicyManager](https://github.com/enzymefinance/protocol/blob/7200e4d3cb76603af2e52aca97f15088853af532/contracts/release/extensions/policy-manager/PolicyManager.sol)
- **[Morpho V2](https://github.com/morpho-org/vault-v2)** — Adapter permissions and exposure caps. [VaultV2](https://github.com/morpho-org/vault-v2/blob/dabb6ed26ba0f9d51e72f7fd8ddf683e3aae3a1e/src/VaultV2.sol) · [Adapters](https://github.com/morpho-org/vault-v2/tree/dabb6ed26ba0f9d51e72f7fd8ddf683e3aae3a1e/src/adapters)

### Hybrid ZK and on-chain validation

Investigate combining native Solidity validation with zero-knowledge proofs to extend the expressiveness and computational capabilities of transaction guards.

Explore which constraints are best enforced directly on-chain and which benefit from verifiable off-chain computation, including historical data aggregation, portfolio-wide risk calculations, complex strategy mandates and dynamic risk parameter updates.

Evaluate data authenticity, dataset completeness, proof-to-calldata binding, execution-time state changes, proving latency, verification costs and trust assumptions.

Technologies to investigate include [RISC Zero](https://github.com/risc0/risc0), [SP1](https://github.com/succinctlabs/sp1) and [Brevis](https://coprocessor-docs.brevis.network/).

**Maximize expressiveness per line of audited Solidity while maintaining enforceable security boundaries.**
