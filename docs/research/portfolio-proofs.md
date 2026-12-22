# Portfolio mandates above Guard V2

**Design sketch for review.** [Guard V2](../specification.md) remains independently deployable. This extends the [batch proof proposal](proofs.md) for mandates that need more information than one call exposes. All limits and data assumptions below are illustrative.

## What should a proof buy us?

A manager can use any optimizer to propose trades. The vault needs evidence that the trades fit the mandate. Proving that an optimizer ran is useful only if following that algorithm is itself a requirement.

Ordinary code can compute all these predicates given the inputs. A validity proof lets a contract verify expensive computation without replaying it. Zero knowledge additionally lets a manager withhold inputs such as licensed observations or private model weights while proving compliance with a previously committed model. Public trades, outputs and repeated accept/reject decisions can still leak information. A hosted prover may see the inputs.

| Decision | Start with | When a proof earns its place |
|---|---|---|
| Can this caller borrow in this market? | V2 policy, market tuple validator, receiver and value checks | Rarely. Even a large static permission set can use Merkle membership. |
| Is the vault within its debt and turnover limits? | Live debt reads and persistent counters | Many interacting windows, portfolios or private mandates with authenticated history |
| How much exposure do several wrappers share? | Reviewed position readers and a registry of underlying assets | Deep look-through across many holdings, with complete authenticated holdings and holdings-to-factor mappings |
| Is the allocation safe under the approved scenarios? | A few caps in Solidity | Revalue every position under hundreds of shocks or derive a limit from a large observation history |
| Did the trade settle safely? | Measure actual receipts, debt, allowances and health in the vault | A proof can supply bounds. Execution must enforce them. |

The [production sample](results.md) found 174 of 187 IPOR Morpho borrow actions inside callbacks. Counting only outer selectors would miss most of that activity. The first prototype should exclude callbacks and unknown routers until it can account for every relevant leg.

## Start with a proof that survives a change in balances

Consider one vault with cash and one risky asset. The mandate limits loss under a historical replay to 2% of NAV and independently caps that asset at 25% of NAV. Assume cash is stable in the reporting unit, with no debt or other exposures. The example uses a historical stress test, which offers no guarantee about future losses.

1. An approved publisher commits a complete daily series of 366 positive closing prices for the asset, with fixed currency, scale, venue, cut-off and observation IDs. Governance specifies the expected dates and publisher. The contract accepts one canonical dataset per epoch.
2. A deterministic program verifies the series against that commitment, checks each expected date once in order and computes the worst one-day decline in basis points. For each adjacent pair use `ceil(10000 * max(previous - current, 0) / previous)`. Take the maximum of those values and a policy-defined minimum shock.
3. Anyone can submit the proof. The vault verifies it against the approved program and stores the shock for that asset, epoch, dataset and policy until expiry. The result is reusable because it depends only on the series and configuration. It grants no trade authority.
4. On each allocation, apply V2 and the volume budget, execute, then read the live portfolio. Require positive NAV, `exposure * 10000 <= NAV * 2500` and `exposure * shockBps <= NAV * 200`. Use checked wide arithmetic, round exposure up and NAV down, and reject unsupported positions. Revert the whole batch on failure.

At a 1,000 bp shock and $10m NAV, stress allows $2m versus the separate $2.5m cap. Starting at $1.8m, a $200k increase fits at unchanged NAV. If settlement costs reduce NAV to $9.99m while exposure reaches $2m, the new ceiling is $1.998m and the batch reverts. The history proof remains valid. No trade-specific proof was needed.

**Why prototype this first?** It isolates the expensive data calculation from the time-sensitive trade. Compare against simply trusting a publisher to sign the shock. If governance already trusts that publisher to calculate it, the proof may add little. Its value increases when multiple sources supply data and the manager must show exactly how the mandate combined them.

## When the proof depends on the trade

For correlated positions, individual caps can be too crude. For example, an allocation can pass each asset cap and breach a common issuer limit once wrapper holdings are expanded. Use a batch proof when the approved computation depends on both the portfolio and the proposed change.

```text
authenticated positions + approved data + mandate + ordered batch
                     -> deterministic risk program
                     -> proof and public settlement bounds
strategist -> vault verifies authorization, proof and current inputs
           -> V2 checks each call -> execute -> measure -> commit or revert
```

**Statement.** For the complete approved position universe and this exact batch, every outcome inside the published bounds satisfies every required scenario and concentration limit. The program must derive those bounds or verify them conservatively. A successful simulation of one outcome is insufficient.

For a simple linear case let each final asset quantity lie in [lo, hi]. For each scenario, compute a lower bound on stressed equity using lo for positive coefficients and hi for negative coefficients, including liabilities with the correct sign. Compare with the mandate's equity floor. For percentage limits use a conservative positive denominator. Check every quantity against its interval at settlement, including unchanged positions on which the proof relies. Reject nonlinear instruments until a reviewed bound exists. Measuring the entire portfolio may dominate cost, so benchmark this explicitly.

### Integration with the vault

Prefer a sibling entry point such as `processorWithProof(batch, authorization, proof)` sharing the internal V2 execution loop. This is an optional ABI addition to the [migration plan](../compatibility.md). Preserve the original processor for permitted operations. Resolve the real caller's role and policy at both entry points. A vault-wide rule must require the relevant certificate or batch proof on **every** route that can increase covered exposure, including automation. A shared adapter holding the role becomes the caller under V2. If the ABI must stay fixed, isolate adapters by mandate with authenticated callers and matching vault policies, and close direct bypasses.

1. Lock execution, authenticate the strategist and resolve governance-controlled configuration. Pin verifier, program identity, policy version, position registry, data sources and settlement logic. An update invalidates affected authorizations. Prevent changes during execution.
2. Reconstruct the public statement with canonical typed encoding. Bind chain ID, vault, entry point, strategist, mandate and configuration hash, ordered targets, values and full calldata hash, snapshot and dataset IDs, bounds hash, budget state if used, nonce and expiry. Check array lengths. The verifier must consume exactly that statement. Never trust a prover-supplied program ID.
3. Check current anchors and freshness, verify the proof, consume the nonce and reserve capacity before external effects. Recheck live inputs used by the proof or enforce proven ranges. A historical block root alone cannot establish current balances after a deposit, withdrawal, accrual or liquidation.
4. Run all V2 checks, including nested destinations, and any intermediate risk checks. Enforce mandatory settlement bounds, update accounting and emit the authorization ID and measured usage atomically. A revert rolls back reservations and nonce consumption. Serialize conflicting batches against the same budget state.

## Volume throttles need a ledger

Define volume before designing the proof. For a first swap mandate charge gross input value per executed swap, once per defined economic leg, in a common quote unit at the approved execution price, rounded up. Count both directions. An $80k buy followed by an $80k sale consumes $160k even if inventory is unchanged. Approvals consume no swap budget. Define separate limits for borrowing, bridge transfers and orders. Deny routes where intermediate flows cannot be measured or safely bounded.

- **Scope.** Check both vault-wide and strategy budgets. Use stable IDs so key rotation, policy upgrades and a second curator cannot reset usage.
- **Window.** For a conservative trailing 24 hours, keep the current UTC hour and the previous 24 hourly buckets, tagged with their absolute hour. This includes up to one extra hour. Expire by chain time, handle long gaps and test boundary bursts. Use timestamped events if exact expiry matters.
- **Execution.** Reserve the maximum input value before calling out. Settle against measured gross spend and release unused capacity. Reject an overrun. Where only an upper bound is observable, charge the full bound. Final net balance changes cannot measure round trips.
- **Scale.** For many windows, start from an on-chain ledger root and prove a transition. Bind elapsed time, every mandatory charge and the new root. Accept only the current predecessor. For variable fills, charge the proven maximum or append measured receipts to a mandatory on-chain queue and reserve capacity until reconciled. A prover-selected list of prior trades permits omissions. Ensure another operator can reconstruct the ledger.
- **Asynchronous fills.** Reserve full outstanding notional and risk until authenticated fill or cancellation arrives. An unfilled order can outlive a turnover window. Keep its reservation active and timestamp realized volume at fill. Defer cross-chain shared budgets until there is a single reservation authority or explicit per-chain sublimits.

## Data ingestion is a separate trust decision

| Input | Anchor | Reject when |
|---|---|---|
| Positions and debt | Live protocol readers for a governed registry, or a verified state root with authenticated reads and live reconciliation | Missing market, untracked liability, changed wrapper mapping or stale snapshot |
| Current valuation | Configured feed per asset and quote unit with explicit decimals, age and deviation rules | Nonpositive, future, stale or inconsistent observations |
| Historical or licensed data | Authorized signed manifest or on-chain commitment with source, schema, epoch, sequence range, count and root | Missing intervals, duplicates, wrong units, superseded root or cherry-picked source subset |
| Private model | Governance-approved commitment to parameters and program version | Prover chooses new weights or substitutes a different model |

A signature establishes provenance. A proof establishes processing. Neither establishes that the publisher reported reality or disclosed every liability. Require an independent inventory mechanism, restrict all routes that can create positions, and define coverage for pending orders and external accounts. For multiple feeds specify quorum, outlier handling and missing-data behavior in advance. For example, [Chainlink's feed API](https://docs.chain.link/data-feeds/api-reference) exposes answer, decimals and update time. The mandate still needs a freshness threshold.

On stale inputs or prover outage, stop new risk. Preserve ordinary exits and separately authorize narrowly defined, measured unwinds. Test actual hooks, buffers and outstanding orders. A generic withdrawal or swap can increase concentration elsewhere.

## Development sequence

1. **Write a reference evaluator.** Fix units, rounding, input schema and rejection codes. Build deterministic fixtures for the two-asset example and the gross-volume ledger. Compare against independent hand calculations and a direct Solidity baseline.
2. **Prove one epoch.** Run the same integer evaluator in a Rust zkVM. Compare [RISC Zero's receipt and image ID](https://docs.rs/risc0-zkvm/latest/risc0_zkvm/struct.Receipt.html) with [SP1's program key and public values](https://github.com/succinctlabs/sp1-contracts/blob/main/contracts/src/ISP1Verifier.sol). Pick one for the spike. Test real verification, altered public outputs, wrong programs and stale roots. Consider a specialized circuit only after profiling a stable bottleneck.
3. **Run in shadow mode.** Replay representative archived batches with reconstructed state on a fork. The call archive alone lacks complete positions and prices. Compare verdicts and costs with direct checks. Measure proof latency at p50 and p95, verification gas including data and reads, cost per accepted batch, reuse per epoch and stale-proof retries.
4. **Gate a narrow mandate.** Require identical decisions on reference vectors, rollback on failed settlement and no alternate route around the mandate. Test omitted debt, duplicate data, decimal mismatches, competing batches, policy rotation, budget rollover, adverse fills and exits during outage. Move to per-batch proofs only if proof generation fits the execution deadline and cheaper reusable limits cannot express the mandate.

The first product decision is which guarantee deserves independent verification. A public turnover cap needs accounting. A private or computationally intensive risk calculation over authenticated data is the stronger proof candidate.
