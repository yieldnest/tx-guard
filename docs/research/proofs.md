# Proofs for transaction authorization

Excerpt from [ZK proofs in the YieldNest stack](https://github.com/yieldnest/yieldnest-vault/blob/afa6adf99dca87091c9521691274e074252c7822/docs/zk-proofs.md#execution), 14 December 2026. This is an alternative design. The [proposed core](../specification.md) requires no proof infrastructure.

[Veda's Manager](https://docs.veda.tech/architecture-and-flow-of-funds/core-components) and [Makina's Caliber](https://docs.makina.finance/contracts/core/caliber/contract.Caliber) use Merkle membership for permitted instructions. This is a useful baseline before implementing a zkVM policy.

```text
Authorized strategist
    -> Proposed ProofProcessor adapter
        -> Verify policy, proof, nonce and deadline
        -> BaseVault.processor
            -> Guard.validateCall for each operation
            -> External calls
        -> Check realized postconditions or revert the transaction
```

- **Integration point.** [IValidator](https://github.com/yieldnest/yieldnest-vault/blob/afa6adf99dca87091c9521691274e074252c7822/src/interface/IValidator.sol) receives only target, ETH value and target calldata. [Guard](https://github.com/yieldnest/yieldnest-vault/blob/afa6adf99dca87091c9521691274e074252c7822/src/module/Guard.sol#L9) returns after the custom validator, skipping generic parameter checks. [VaultLib.processor](https://github.com/yieldnest/yieldnest-vault/blob/afa6adf99dca87091c9521691274e074252c7822/src/library/VaultLib.sol#L492) forwards that same calldata to the target. An outer adapter gives a batch proof its own argument and preserves existing Guard behavior.
- **Authority.** In an opt-in deployment the adapter holds `PROCESSOR_ROLE`. Authenticate strategists at the adapter. Inventory other role holders, hooks and emergency paths. Any direct processor authority can bypass the adapter. Preserve required automation deliberately.
- **Binding.** Commit to chain, vault, adapter, strategist, ordered targets, values and full calldata, policy version, program identity, snapshot, nonce and expiry. Use unambiguous encoding, equal array lengths, single-use authorization and reentrancy protection.
- **Execution.** A proof of simulation can go stale. Enforce minimum output, authorized recipients, residual allowances and relevant final-state limits on-chain. Retain per-call restrictions for intermediate states. A timelocked policy update must invalidate obsolete proofs.
- **Failure.** An unavailable prover should halt proof-dependent allocations without disabling ordinary exits. Test that separation with actual hook and buffer configurations.

[Portfolio mandates and ZK proofs](portfolio-proofs.md) extends this sketch with reusable risk calculations, trade-specific bounds and persistent volume accounting.
