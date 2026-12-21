# Migrating YieldNest processor rules to Tx Guard

[Guard V2 specification](specification.md) · [Observed call signatures](research/calls.md) · [Lending markets](research/lending-calls.md)

Use the existing vault as the execution host. Keep custody, the external processor ABI and the role check in the vault. The proposed guard authorizes calls on behalf of that host. It must receive the authenticated processor and resolve `SELF` to the vault even when the validator lives in a separate contract.

## Existing contracts and proposed changes

| Surface | Current behavior | Migration requirement |
|---|---|---|
| [BaseVault.processor](https://github.com/yieldnest/yieldnest-vault/blob/afa6adf99dca87091c9521691274e074252c7822/src/BaseVault.sol#L959) | Restricts execution to `PROCESSOR_ROLE`. | Preserve this check and resolve the caller's policy at the trusted entry point. Inventory automated callers, including hooks. |
| [VaultLib.processor](https://github.com/yieldnest/yieldnest-vault/blob/afa6adf99dca87091c9521691274e074252c7822/src/library/VaultLib.sol#L492) | Checks and executes each action in sequence. | Check array lengths before execution. Preserve return data and atomic failure. Check live conditions immediately before the affected call. |
| [Guard](https://github.com/yieldnest/yieldnest-vault/blob/afa6adf99dca87091c9521691274e074252c7822/src/module/Guard.sol) | Rules are shared by target and selector. An active custom validator bypasses the address loop. | Key by policy as well. Require every generic predicate and the configured validator to pass. Reconstruct the intended restrictions on each legacy custom rule. |
| [IValidator](https://github.com/yieldnest/yieldnest-vault/blob/afa6adf99dca87091c9521691274e074252c7822/src/interface/IValidator.sol) | Receives target, ETH value and calldata before execution. | Reuse where sufficient. Caller-aware checks need trusted context. Actual receipt checks require the host to observe settlement. |
| [Rule verification](https://github.com/yieldnest/yieldnest-vault/blob/afa6adf99dca87091c9521691274e074252c7822/script/verification/RulesVerification.sol) | Compares activation, parameter types, array flags and allowlists. | Also verify the validator address, policy assignment, layout, value cap, shared-set contents and required settlement checks. |

## Translation checklist

Start with the existing [rule builders](https://github.com/yieldnest/yieldnest-vault/tree/afa6adf99dca87091c9521691274e074252c7822/script/rules). For each rule record its chain, host, caller, target, signature, approved use, value, ABI and economic limits.

| Legacy expression | Proposed treatment |
|---|---|
| Vault-only receiver or owner | Use `SELF` for exactly that field. Keep explicitly authorized external recipients separate. |
| Address allowlist | Translate to `EQ` or `IN`. An empty legacy allowlist accepted any address. An empty V2 set denies every value. Review before selecting `ANY`. |
| `UINT256` placeholder | Recover the ABI type. The old rule imposed no numeric limit. Choose an explicit range or constant, or document why unrestricted input is safe. |
| Array flag, nested payload or callback | Require a dedicated decoder and validation of every nested action and destination. Deny unsupported layouts. |
| Payable call | Record a maximum in wei. Test nonzero wrapping flows that a default zero cap would reject. |
| Custom validator | Review the code and configuration. Old generic parameters may never have been enforced. Replaying only successful paths cannot demonstrate equivalent denial behavior. |

## Release evidence

1. Produce a per-strategist permission diff. Flag new targets, looser bounds, omitted validators and previously unrestricted fields. Explicitly approve any changed semantics.
2. On a fork, replay representative approvals, vault allocations, withdrawals and emergency unwinds. Change one field at a time to test rejection. Include zero approval resets, wrong beneficiaries, disabled policies and unexpected ETH.
3. Test outcomes independently of calldata. For swaps, simulate an underfill and assert full rollback. For borrowing, verify resulting debt and health after the complete batch. Keep those routes disabled until their required checks exist.
4. Verify legacy storage and proxy configuration survive the upgrade. Stage rules while inactive, then activate once. No V2 denial may fall through to a legacy rule. Verify revocation and rehearse recovery under the actual governance roles.

## Research provenance

The [study](research/README.md) is a snapshot of the YieldNest vault research workspace, including the offline explorer, decoded call archive and lending tables. The vault source links use revision `afa6adf`. Some research artifacts were local additions to that checkout. The sample describes observed instructions rather than an approved production policy. Never automatically import observed addresses, approvals or amounts into a permission set.
