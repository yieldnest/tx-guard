# Designing the Solidity policy builder from observed calls

**Recommendation.** Build a small policy compiler around [Guard V2](../specification.md). Give curators reusable actions with named fields, permitted combinations, budgets and outcomes. Compile each action to exact target rules and reviewed Solidity modules. Keep the 95–98% goal for **whole intended workflows** in a specified vault population. Measure it again on unseen YieldNest batches before using it as a product claim.

## What coverage means

Run `python3 docs/research/composables.py` from the repository root. The [script](composables.py) uses the [archive](calls.zip), [batch ledger](batches.csv) and [router traces](veda-router.csv). It checks all 3,921 primary batches against reported outer counts and includes the 925 decoded callback actions. A batch passes a classification only if every observed instruction matches. See [method and sampling limits](README.md).

There are three separate questions.

1. **Can we locate fields?** Exact fixed ABI layouts account for 12,267 of 13,967 instructions but just 2,335 complete batches (59.55%). Adding the observed swap envelopes gives 3,605 (91.94%). Adding the flash-loan envelope reaches 3,751 (95.66%). That figure still includes unknown static functions and opaque instructions inside routes.
2. **Do we have a candidate action family?** The table below groups exact signatures by selector, fuse and selected nested shapes. Each row assumes support for the preceding rows. It is an engineering estimate of the integrations required. An IPOR fuse can perform multiple underlying calls, so each needs a mapping to the actual YieldNest execution path.
3. **Can we safely execute?** Unmeasured. This requires reviewed target versions, authenticated state, actual policy values, full nested decoding, settlement and denial tests. Historical success supplies none of those guarantees.

| Cumulative candidate families | Whole batches | Share |
|---|---:|---:|
| ERC-20 and Permit2 approvals, ERC-4626, Morpho, Aave, Euler | 1,173 | 29.92% |
| Add Morpho callbacks and the two observed V4 router command forms | 1,562 | 39.84% |
| Add the approval → 0xe21fd0e9 swap pattern | 2,468 | 62.94% |
| Add HyperCore orders | 3,386 | 86.36% |
| Add CCTP-style sends and receives | 3,590 | 91.56% |
| Add remaining swapper variants | 3,687 | 94.03% |
| Add Spark, Compound, deposit and wrap/unwrap candidates | 3,725 | 95.00% |
| Add fee, bulk and HyperCore account operations | 3,788 | 96.61% |
| Add CCIP and two further bridge selectors | 3,839 | 97.91% |

**The headline is sensitive to the population.** At the final tier, IPOR scores 98.25% and Veda 96.42%. Averaging coverage equally across vaults gives 89.32%. Only 47 of 63 vaults have every observed batch classified. Removing the busiest vault by batch count from each protocol gives 96.91%. Applying the same labels to the 2,131 supplemental batches gives just 667 (31.30%). The supplemental sample includes 57 opaque batches and many missing module labels. This is a portability check on the classifier, not an estimate of actual YieldNest coverage.

Two specializations dominate. Dropping HyperCore orders alone loses 918 batches, 909 from one vault. Dropping the leading aggregator pattern loses 906. Build these only for mandates that use them. The 82 remaining primary batches include 48 with unrecognized IPOR modules as their sole unmatched family. An unknown target needs identification before it can even qualify for a custom validator.

## Which checks deserve built-in support?

| Observed evidence | Builder behavior |
|---|---|
| All 369 Veda ERC-4626-style deposits sent shares to the vault. All 966 withdrawals and six redemptions used the vault as both owner and recipient. | Default beneficiary and owner fields to SELF. Require an explicit exception for other receivers. |
| 2,734 exact ERC-20 approvals included 1,270 resets and 1,464 finite positive amounts. Per-vault token/spender pairs totaled 51. Independent lists would admit 138 combinations. | Configure spenders per token, allow resets and check allowance after use. Show all newly enabled pairs in the policy diff. |
| In 910 IPOR swapper calls the first nested approval matched the outer input token and amount and the next call's target. | Derive the approval from the spend leg. Check token, spender and maximum spend together. The second call still needs a reviewed decoder, recipient checks and a settlement floor. |
| All 334 Permit2-style approvals used maximum uint160 amount and uint48 expiry. Excluding those batches lowers the final candidate figure to 89.39%. | Recognize the format and flag unlimited access. Require scoped approval or an explicit reviewed policy. Count rewritten workflows separately from unchanged replay. [Permit2 interface](https://github.com/Uniswap/permit2/blob/main/src/interfaces/IAllowanceTransfer.sol) |
| The same 0x53116237 selector appeared in both Aave V4 supply and borrow fuses. | Pin chain, target, version and ABI before assigning semantics. Display whether this operation creates debt. |
| The 339 Veda router instructions used 334 instances of commands 0x10 and five of 0x1004, all with actions 0x060c0f. | Start with two exact command grammars. Check all inner fields including recipients, asset paths, deadlines and any sweep. Reject extra commands. |

## A concrete builder format

Illustrative configuration for one USDC allocation, with arbitrary example limits. The asset and vault aliases resolve to reviewed deployments on one chain. No policy interpreter is required in Solidity.

```yaml
mandate: liquidity
action: erc4626.deposit
market: approvedVaultA
inputs:
  asset: USDC
  assets: {min: 1, max: 100000000000}
  receiver: SELF
approval:
  spender: approvedVaultA
  amount: assets
  residual: 0
budgets:
  - {scope: vault, asset: USDC, grossIn: 500000000000, window: 24h}
settle:
  priceSource: approvedShareValuation
  maxLossBps: 20
  marketCapBpsOfNav: 1500
```

The same components should be reusable independently.

| Component | What the compiler emits | Enforcement point |
|---|---|---|
| Call grant | Authenticated strategist → policy → exact target, selector, ETH cap, ABI length and V2 word predicates | Before each call |
| Related fields | Per-target sets, tuple membership or equality between explicitly decoded fields | Before execution and during nested decoding |
| Action sequence | Allowed order and cardinality, shared token/spender/amount, optional reset, no extra calls between grant and use | Batch preflight plus live per-call checks |
| Budget | Stable scope and asset key, unit, window and gross debit | Reserve before effects, settle from measured usage, revert atomically |
| Outcome | Named balance or position readers, price source, freshness, rounding and limit | After the relevant leg or after repayment |
| Specialist module | Versioned parser and required postconditions bound to one call or workflow | At the same boundaries as ordinary checks |

For the example, compile `approve(market, amount) → deposit(amount, SELF) → optional approve(market, 0)`. Require the actual market asset to equal the approved token. A standalone approval fails even when every word passes. Measure assets spent, shares received and residual allowance. Check the value of shares using the approved valuation source, then check the market's final NAV share. Book actual gross spend against the shared vault budget, including across strategists. A later withdrawal cannot refund turnover. A failure rolls back every leg.

For a second strategy, reuse the approval, budget and settlement machinery and replace the deposit parser with a swap parser. Measure the input/output value relationship against an independent price. For leverage, authenticate the callback and its plan, run the same call grants inside it, then measure debt and collateral after repayment. For orders and bridges, reserve capacity until a verified fill, cancellation or destination receipt. Local submission cannot settle a remote position.

## What an override is allowed to do

A custom module may supply a missing decoder, add a predicate or define a protocol-specific measurement. It cannot grant an inactive selector, raise the ETH cap, waive mandatory budgets, change the authenticated caller or suppress settlement. Bind it to governance-approved code and configuration. Bound recursion, input lengths and call counts. Reject unknown suffixes, callbacks and commands. Preview all shared-policy changes before activation. Keep emergency exits on separate, tested permissions.

Useful precedents include [Zodiac Roles' typed field patterns](https://docs.roles.gnosisguild.org/sdk/conditions), [Enzyme's policy hooks](https://docs.enzyme.finance/enzyme-blue-protocol/architecture/release), [Morpho's grouped allocation caps](https://github.com/morpho-org/vault-v2) and [Circle's cross-domain message fields](https://developers.circle.com/cctp/references/technical-guide). These inform separate parts of the design.

## Acceptance criteria for a real 95% claim

Freeze the template catalog before collecting a second period of YieldNest workflows. Have reviewers label intended operations independently of whether a template exists. Count a batch as out of the box only if it needs configuration alone, every leg maps to reviewed code and all settlement tests pass. Report unchanged, rewritten, custom, intentionally denied and unresolved batches separately. Keep unresolved intended workflows in the denominator. Report equal-vault coverage and high-value actions separately.

Mutate each accepted workflow with a wrong beneficiary, crossed token/spender pair, excess approval, inserted command, stale price, underfill or split budget spend. Include the same actions nested in callbacks. Require rollback and test legitimate unwinds independently. Ship a template only after both acceptance and rejection evidence exists.
