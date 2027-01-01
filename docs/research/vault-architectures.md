# Who can execute what? Eight approaches to transaction guards

**Source review · 30 December 2026** · [Guard V2 proposal](../specification.md) · [Policy builder study](composables.md)

A strategist wants to approve a spender and deposit 10,000 USDC. Can they approve a million, omit the deposit, change the recipient or accept fewer shares than the mandate allows? The answer depends on **what governance authorized as a unit**, which inputs it left open and who verifies the outcome.

The comparison follows the named execution paths at the linked source revisions. Deployment roles, proxy versions and enabled policies can differ. The [IPOR and Veda study](results.md) measures usage separately. Zodiac is included as a permission layer for a smart account. YieldNest here means the existing processor. Proposed V2 features appear only in the recommendations.

## Decision map

| System and entry point | Who may submit | What the permission covers | What can still reject the result |
|---|---|---|---|
| YieldNest · `processor` | Processor role | Shared target + selector rule, then address checks or a validator | Call failure. The generic loop has no economic settlement step. |
| Mellow · `Subvault.call` | Caller role plus proof or stored grant | One call, ranging from a caller/target/selector grant to exact bytes or a custom predicate | Target failure. Allocation limits live separately. |
| Veda · `manageVaultWithMerkleVerification` | Authorized caller with a matching strategist root | Each target, selector, decoder, ETH presence and decoder-selected fields | Manager checks unchanged vault share supply across the batch. |
| Makina · `Caliber.managePosition` | Operator designated by the machine endpoint | Approved command sequence with fixed and variable state, plus approved position accounting | Direction, recovery mode, cooldown and loss checks on measured changes |
| IPOR · `PlasmaVault.execute` | Restricted executor, normally ALPHA | Enabled fuse code and the grants that code enforces | Fuse-specific checks and configured market limits after refresh |
| Enzyme Blue · `callOnExtension` | Fund-authorized asset manager on the integration path | Adapter action and its declared asset flows, subject to enabled fund policies | Measured amounts, approval cleanup and policy hooks |
| Morpho Vault V2 · `allocate` | Allocator on the explicit allocation path | Enabled adapter and its interpretation of the supplied data | Absolute and relative limits for each allocation ID returned |
| Zodiac Roles v3 · `execTransactionWithRole` | Authenticated role member | Target/function scope, operation and conditions on the transaction or unpacked calls | Execution success controls allowance consumption. No built-in share-receipt check in this path. |

A Merkle proof establishes membership in a configured set. The leaf definition determines which variations are allowed. A selector grant, a decoded argument grant and a complete command sequence can all use Merkle proofs and authorize very different behavior.

## One transaction, eight decisions

Assume the mandate requires the approval and deposit to be inseparable, spend the same amount, leave no allowance and receive shares in the intended account. The examples below distinguish what the caller supplies from what the system derives.

### YieldNest · shared call rules

The [processor manager](https://github.com/yieldnest/yieldnest-vault/blob/680d74bc22bec02b8dd653307339bd067b42e1ae/src/BaseVault.sol#L799-L827) installs rules. [BaseVault](https://github.com/yieldnest/yieldnest-vault/blob/680d74bc22bec02b8dd653307339bd067b42e1ae/src/BaseVault.sol#L956-L963) checks the processor role once. [VaultLib](https://github.com/yieldnest/yieldnest-vault/blob/680d74bc22bec02b8dd653307339bd067b42e1ae/src/library/VaultLib.sol#L441-L459) checks each call immediately before the vault executes it. [Guard](https://github.com/yieldnest/yieldnest-vault/blob/680d74bc22bec02b8dd653307339bd067b42e1ae/src/module/Guard.sol#L9-L35) requires an active target/selector and checks configured address words. Empty address lists are unrestricted. A custom validator returns before the generic parameter loop.

**Deposit test.** Pin the spender on the token and the receiver on the share vault. The ordinary rules can still allow a standalone approval or mismatched amounts. The validator sees one target, value and payload. The processor does not give it the next call or a post-deposit observation. A successful low-level call also needs token-specific return handling.

### Mellow Flexible Vaults · a choice of verifiers

[CallModule](https://github.com/mellow-finance/flexible-vaults/blob/eae6025608db1ee220c0a1d70bcc36d095205520/src/modules/CallModule.sol#L12-L20) asks the configured [Verifier](https://github.com/mellow-finance/flexible-vaults/blob/eae6025608db1ee220c0a1d70bcc36d095205520/src/permissions/Verifier.sol#L59-L156) before the subvault calls out. The caller needs `CALLER_ROLE`. Separate roles manage the stored grants and Merkle root.

| Mode | Bound by the authorization |
|---|---|
| On-chain compact or Merkle compact | Caller, destination and selector. Neither encodes ETH value or argument constraints. |
| Merkle extended | Caller, destination, exact value and complete calldata |
| Custom verifier | The leaf commits to verifier and verification data. Its code decides which fields to check. |

**Deposit test.** A [bitmask](https://github.com/mellow-finance/flexible-vaults/blob/eae6025608db1ee220c0a1d70bcc36d095205520/src/permissions/BitmaskVerifier.sol#L30-L76) can pin the token, approval selector, spender and zero ETH while leaving the amount open. It enforces matching mask length. A separate deposit grant does not require the approval to be consumed. Exact leaves can pin both amounts independently and still allow one call alone. Review every available permission mode for the same operation.

The published [tKR2 subvault configuration](https://github.com/mellow-finance/flexible-vaults/blob/eae6025608db1ee220c0a1d70bcc36d095205520/scripts/jsons/ethereum%3AtKR2%3Asubvault1.json) contains 20 custom and five compact Merkle entries, including a fixed TermMax router spender with a variable amount. This is a configuration example. The [RiskManager](https://github.com/mellow-finance/flexible-vaults/blob/eae6025608db1ee220c0a1d70bcc36d095205520/src/managers/RiskManager.sol#L123-L185) limits capital allocated to subvaults separately from per-call validation.

### Veda BoringVault · a strategist-specific projection of calldata

An authorized administrator sets [a root per strategist](https://github.com/Veda-Labs/boring-vault/blob/fd4ecc963bcffa973a455d707459f431c82d31c1/src/base/Roles/ManagerWithMerkleVerification.sol#L97-L104). The [manager loop](https://github.com/Veda-Labs/boring-vault/blob/fd4ecc963bcffa973a455d707459f431c82d31c1/src/base/Roles/ManagerWithMerkleVerification.sol#L133-L162) selects it by caller, checks array lengths and pause status, verifies each action and invokes [BoringVault.manage](https://github.com/Veda-Labs/boring-vault/blob/fd4ecc963bcffa973a455d707459f431c82d31c1/src/base/BoringVault.sol#L47-L69). Any independent authority to call `manage` needs separate review.

[Leaf construction](https://github.com/Veda-Labs/boring-vault/blob/fd4ecc963bcffa973a455d707459f431c82d31c1/src/base/Roles/ManagerWithMerkleVerification.sol#L242-L288) binds decoder address, target, whether ETH is nonzero, selector and packed decoder output, with a Drone target appended when applicable. The decoder may reject inputs.

**Deposit test.** The reference [approval decoder](https://github.com/Veda-Labs/boring-vault/blob/fd4ecc963bcffa973a455d707459f431c82d31c1/src/base/DecodersAndSanitizers/BaseDecoderAndSanitizer.sol#L14-L17) returns the spender and the [deposit decoder](https://github.com/Veda-Labs/boring-vault/blob/fd4ecc963bcffa973a455d707459f431c82d31c1/src/base/DecodersAndSanitizers/Protocols/ERC4626DecoderAndSanitizer.sol#L12-L19) returns the receiver. Changing either amount leaves those outputs unchanged. The final supply check concerns BoringVault shares, not shares received from the destination. The [flash-loan callback](https://github.com/Veda-Labs/boring-vault/blob/fd4ecc963bcffa973a455d707459f431c82d31c1/src/base/Roles/ManagerWithMerkleVerification.sol#L172-L232) authenticates the lender and intent, then re-enters the manager by external self-call. Review the manager's own root for that path.

### Makina · Caliber instructions, accounting and exceptions

**Who sets the boundary.** [Caliber](https://github.com/MakinaHQ/makina-core/blob/17754af1838e6ca9297fedf49aa88add11149df1/src/caliber/Caliber.sol#L110-L137) resolves the operator and risk authorities through the hub machine endpoint. The [risk manager schedules an instruction root](https://github.com/MakinaHQ/makina-core/blob/17754af1838e6ca9297fedf49aa88add11149df1/src/caliber/Caliber.sol#L507-L539). The configured delay precedes activation. The risk manager, security council or an instruction-root guardian can cancel before expiry. [Loss limits and cooldowns](https://github.com/MakinaHQ/makina-core/blob/17754af1838e6ca9297fedf49aa88add11149df1/src/caliber/Caliber.sol#L540-L575) use a separate risk-manager timelock authority.

**What an operator can vary.** Each [instruction](https://github.com/MakinaHQ/makina-core/blob/17754af1838e6ca9297fedf49aa88add11149df1/src/interfaces/ICaliber.sol#L57-L81) carries Weiroll commands and an array of state values. The [Merkle leaf](https://github.com/MakinaHQ/makina-core/blob/17754af1838e6ca9297fedf49aa88add11149df1/src/caliber/Caliber.sol#L923-L969) commits to the commands, a bitmap and the selected state entries, position ID, debt flag, group ID, affected tokens, position tokens and instruction type. Unselected state entries are variable under this check. Review how every variable entry is used, including encoded bytes forwarded downstream.

**Deposit test.** An approved script could fix the vault and beneficiary, reuse one variable amount for approval and deposit, and include a reset. Removing a command changes the leaf. Reusing the amount enforces equality but sets no upper bound. An amount ceiling or zero residual allowance still needs an enforceable check. [Execution](https://github.com/MakinaHQ/makina-core/blob/17754af1838e6ca9297fedf49aa88add11149df1/src/caliber/Caliber.sol#L1018-L1027) delegates to the Weiroll VM. The script and accounting logic both need review.

[Position management](https://github.com/MakinaHQ/makina-core/blob/17754af1838e6ca9297fedf49aa88add11149df1/src/caliber/Caliber.sol#L683-L781) performs the following for each pair in a [batch](https://github.com/MakinaHQ/makina-core/blob/17754af1838e6ca9297fedf49aa88add11149df1/src/caliber/Caliber.sol#L379-L410).

1. Match the management and accounting position IDs and debt flags. Verify the accounting instruction and measure the position before execution.
2. Verify management permission, value affected base tokens and execute the commands.
3. Reuse the accounting instruction to remeasure the position. Compare its change with affected-token value changes using direction-dependent loss bounds. Check recovery mode and a cooldown keyed by position, commands and increase/decrease direction.

The two instructions are individually approved and matched on metadata. Check all permissible pairings for a position. A sound comparison also depends on the token set, prices and accounting program.

**Other entry points have different rules.**

- [Flash-loan management](https://github.com/MakinaHQ/makina-core/blob/17754af1838e6ca9297fedf49aa88add11149df1/src/caliber/Caliber.sol#L413-L443) requires the registry's flash-loan module, an active matching non-debt position and a separately proven flash-loan instruction.
- [Direct swaps](https://github.com/MakinaHQ/makina-core/blob/17754af1838e6ca9297fedf49aa88add11149df1/src/caliber/Caliber.sol#L985-L1016) use token restrictions and a registry-selected [SwapModule](https://github.com/MakinaHQ/makina-core/blob/17754af1838e6ca9297fedf49aa88add11149df1/src/swap/SwapModule.sol#L54-L92). A swapper ID resolves approval and execution targets. The module measures output against the order minimum. Caliber's additional value-loss check and swap cooldown apply when the input is a base token. A position-management proof is not the gate for this path.
- On the spoke, [CaliberMailbox](https://github.com/MakinaHQ/makina-core/blob/17754af1838e6ca9297fedf49aa88add11149df1/src/caliber/CaliberMailbox.sol#L88-L158) separates transfer scheduling, operator dispatch and inbound message authorization by the mechanic. A local call grant alone does not describe the cross-chain authority.

### IPOR Fusion · authorize a module and its permitted markets

[PlasmaVault.execute](https://github.com/IPOR-Labs/ipor-fusion/blob/1613789c4d6a339a51dea6cf3138ca744995b82e/contracts/vaults/PlasmaVault.sol#L413-L446) checks fuse registration and delegates execution in vault storage. Restricted governance functions [register fuses](https://github.com/IPOR-Labs/ipor-fusion/blob/1613789c4d6a339a51dea6cf3138ca744995b82e/contracts/vaults/PlasmaVaultGovernance.sol#L1034-L1055) and [grant market substrates](https://github.com/IPOR-Labs/ipor-fusion/blob/1613789c4d6a339a51dea6cf3138ca744995b82e/contracts/vaults/PlasmaVaultGovernance.sol#L874-L890), meaning the assets, markets or other identifiers a fuse may use. Enforcement depends on the fuse reading those grants.

**Deposit test.** The [ERC-4626 fuse](https://github.com/IPOR-Labs/ipor-fusion/blob/1613789c4d6a339a51dea6cf3138ca744995b82e/contracts/fuses/erc4626/Erc4626SupplyFuse.sol#L102-L127) checks the destination, limits input to available funds, derives the approval and deposit from the same amount, receives shares itself and checks the supplied minimum. The caller can still choose a weak minimum. This version does not separately assert zero residual allowance in that function.

The host includes callback markets when [refreshing balances and checking limits](https://github.com/IPOR-Labs/ipor-fusion/blob/1613789c4d6a339a51dea6cf3138ca744995b82e/contracts/vaults/PlasmaVault.sol#L1905-L1923). The [verified swap fuse](https://github.com/IPOR-Labs/ipor-fusion/blob/1613789c4d6a339a51dea6cf3138ca744995b82e/contracts/fuses/universal_token_swapper/UniversalTokenSwapperWithVerificationFuse.sol#L153-L218) measures executor flows so unrelated vault inflows do not count as swap proceeds. Review the precise fuse version and enabled limits.

#### DeFi Saver Actions as a portable alternative to fuses

DeFi Saver’s [Recipe Creator](https://defisaver.com/features/recipe-creator) uses 100+ actions in production. [Standard actions](https://github.com/defisaver/defisaver-v3-contracts/blob/main/docs/protocol/actions.md) run in the wallet’s context across Safe, DSProxy, DSAProxy and SummerFi. A recipe can pass one action’s actual output into the next.

The [ERC-4626 adapter](https://github.com/defisaver/defisaver-v3-contracts/blob/main/contracts/actions/utils/TokenizedVaultAdapter.sol) handles approvals, deposits and a caller-supplied minimum share count. Tx Guard would still need to restrict the destination and receiver, enforce a meaningful minimum and check portfolio limits after execution.

DeFi Saver [reports audits](https://help.defisaver.com/general/what-is-defi-saver/defi-saver-and-security) of its architecture and Recipe Creator by ConsenSys Diligence and Dedaub. Coverage of this specific adapter revision remains unverified. Before allowing `delegatecall`, review the exact deployed code and its dependencies for each supported wallet.

### Enzyme Blue · adapter-declared flows and policy hooks

The [Comptroller](https://github.com/enzymefinance/protocol/blob/7200e4d3cb76603af2e52aca97f15088853af532/contracts/release/core/fund/comptroller/ComptrollerLib.sol#L218-L252) dispatches to selected extensions. [IntegrationManager](https://github.com/enzymefinance/protocol/blob/7200e4d3cb76603af2e52aca97f15088853af532/contracts/release/extensions/integration-manager/IntegrationManager.sol#L83-L104) checks that the original caller may manage the fund. Its [pre/post logic](https://github.com/enzymefinance/protocol/blob/7200e4d3cb76603af2e52aca97f15088853af532/contracts/release/extensions/integration-manager/IntegrationManager.sol#L291-L408) asks the adapter which assets it needs, maximum spends, minimum receipts and how assets should be provided.

**Deposit test.** In approval mode the manager grants the declared maximum to the adapter, measures balance deltas, checks incoming minima and clears leftover approval. [PostCallOnIntegration](https://github.com/enzymefinance/protocol/blob/7200e4d3cb76603af2e52aca97f15088853af532/contracts/release/extensions/integration-manager/IntegrationManager.sol#L174-L190) passes caller, adapter, selector and measured flows to enabled policies. Even [adapter permission per manager](https://github.com/enzymefinance/protocol/blob/7200e4d3cb76603af2e52aca97f15088853af532/contracts/release/extensions/policy-manager/policies/asset-managers/AllowedAdaptersPerManagerPolicy.sol#L47-L91) can be enforced at this stage by reverting. Review the adapter's declarations and who sets the minima.

[External positions](https://github.com/enzymefinance/protocol/blob/7200e4d3cb76603af2e52aca97f15088853af532/contracts/release/extensions/external-position-manager/ExternalPositionManager.sol#L168-L203) use their own parser and hook. Owner-directed vault calls have a separate [FundDeployer permission](https://github.com/enzymefinance/protocol/blob/7200e4d3cb76603af2e52aca97f15088853af532/contracts/release/core/fund-deployer/FundDeployer.sol#L676-L685) for specific or wildcard arguments.

### Morpho Vault V2 · authorize allocation through an adapter

The curator [schedules configuration changes](https://github.com/morpho-org/vault-v2/blob/dabb6ed26ba0f9d51e72f7fd8ddf683e3aae3a1e/src/VaultV2.sol#L308-L347) by exact calldata. [Explicit allocation](https://github.com/morpho-org/vault-v2/blob/dabb6ed26ba0f9d51e72f7fd8ddf683e3aae3a1e/src/VaultV2.sol#L537-L588) requires an allocator and enabled adapter. The vault transfers assets to the adapter, then applies its returned change to each returned ID and checks absolute and relative limits. An allocator or sentinel may explicitly deallocate. [Forced deallocation](https://github.com/morpho-org/vault-v2/blob/dabb6ed26ba0f9d51e72f7fd8ddf683e3aae3a1e/src/VaultV2.sol#L793-L813) has separate rules.

**Deposit test.** The [Vault V1 adapter](https://github.com/morpho-org/vault-v2/blob/dabb6ed26ba0f9d51e72f7fd8ddf683e3aae3a1e/src/adapters/MorphoVaultV1Adapter.sol#L36-L75) fixes the underlying destination, uses standing approvals, rejects nonempty allocation data and deposits for itself. The allocator chooses the amount without choosing an arbitrary spender. The [market adapter](https://github.com/morpho-org/vault-v2/blob/dabb6ed26ba0f9d51e72f7fd8ddf683e3aae3a1e/src/adapters/MorphoMarketV1AdapterV2.sol#L174-L196) instead decodes market parameters and [returns three IDs](https://github.com/morpho-org/vault-v2/blob/dabb6ed26ba0f9d51e72f7fd8ddf683e3aae3a1e/src/adapters/MorphoMarketV1AdapterV2.sol#L259-L265) for adapter, collateral and market. The host can enforce shared exposure limits only for IDs the adapter reports.

### Zodiac Roles v3 · predicates and consumption across calls

The [owner configures roles and permissions](https://github.com/gnosisguild/zodiac-modifier-roles/blob/675bf08cc1c8a79c3bad4d5f4b09271edf90f001/packages/evm/contracts/core/Setup.sol#L103-L164). [Authorization](https://github.com/gnosisguild/zodiac-modifier-roles/blob/675bf08cc1c8a79c3bad4d5f4b09271edf90f001/packages/evm/contracts/core/Authorization.sol#L29-L184) can unpack a supported bundle, resolve target or function permissions with a global-selector fallback, constrain ETH and delegatecall and evaluate conditions. [Operators](https://github.com/gnosisguild/zodiac-modifier-roles/blob/675bf08cc1c8a79c3bad4d5f4b09271edf90f001/packages/evm/contracts/types/Operator.sol) include array matching, masks, extraction, ratios, custom conditions and allowances.

**Deposit test.** Scope token approval to a spender, constrain the deposit receiver to the avatar and charge a configured allowance. A [ratio check](https://github.com/gnosisguild/zodiac-modifier-roles/blob/675bf08cc1c8a79c3bad4d5f4b09271edf90f001/packages/evm/contracts/core/evaluate/WithinRatioChecker.sol#L10-L34) relates extracted inputs. Each unpacked transaction gets its own extraction context. Consumption can accumulate across the bundle, but separate field checks alone do not link approval to deposit. [Roles](https://github.com/gnosisguild/zodiac-modifier-roles/blob/675bf08cc1c8a79c3bad4d5f4b09271edf90f001/packages/evm/contracts/Roles.sol#L156-L184) persists consumption after successful execution. A successful call can still deliver too few shares.

## What needs review when adding one more market?

| Existing mechanism | When configuration can suffice | When review extends to new code |
|---|---|---|
| YieldNest, Mellow, Zodiac | The existing field checks express the full grant on the new target. | A dynamic decoder, unwrapper or state-dependent condition is missing. |
| Veda | An existing decoder exposes every field the permission must bind. | An important field is omitted or nested calldata changes meaning. |
| Makina | Existing commands and accounting can be reused with new fixed state. | New commands, variable inputs or accounting paths change what the program can do. Review scripts as executable logic even when no new Solidity is deployed. |
| IPOR | An installed fuse already supports the destination and checks the new grant. | A new fuse changes what runs inside vault storage. |
| Enzyme | An approved adapter already describes the asset flows and enabled policies cover them. | A new adapter, position parser or policy defines a new source of truth for flows. |
| Morpho | An existing adapter handles the market and reports every required exposure ID. | New adapter behavior changes destinations, reported IDs or valuation. |

Every row still requires reviewing the target contract, its upgrade authority and the effective permission diff. A reusable validator reduces repeated code review only within its tested assumptions.

## Decisions for Tx Guard

| Requirement | Design choice | Regression test |
|---|---|---|
| Reuse simple permissions | Resolve the authenticated strategist, then exact target and selector. Keep ETH caps and generic predicates mandatory alongside custom validators. | A permissive custom validator cannot bypass a denied receiver or higher ETH value. |
| Bind related instructions without a VM | Accept ordinary Solidity-generated batches. For approved workflows, match a bounded sequence and bind specific fields across adjacent legs. | Reject lone approval, wrong token, larger approval and inserted calls. Allow a safe standalone reset. |
| Make settlement mandatory | Bind the action to trusted readers for spend, receipt and allowance. Derive minimum value from policy independently of the caller's minimum. | Reject underfill, false-return tokens, unrelated inflows and residual authority. |
| Separate turnover from exposure | Charge gross executed spend to stable strategy and vault budgets. Check resulting positions against all relevant shared caps. | Splitting a trade across callers or selling it back cannot restore turnover. |
| Cover every route | Inventory role holders, automation, direct management, callbacks and emergency paths. Bind callbacks to active plans and recheck final positions after repayment. | A denied operation stays denied inside a callback or wrapper. A narrowly scoped unwind still works. |

**First implementation test.** Start with the approval and ERC-4626 deposit above. Compare a 10,000 USDC deposit against a one-million approval, a correct deposit with a wrong beneficiary, and a correct call sequence with an underfill. The first requires a cross-call constraint, the second a field check and the third a measured outcome. A passing implementation needs all three. No programmable control flow is required in Guard.
