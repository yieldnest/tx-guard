# Tx Guard specification · Guard V2

**Design proposal · YieldNest vault processor · December 2026**

Give each strategist a policy. For each call, authorize the target and selector, cap native value, and check fixed ABI words with five operators. Run a Solidity validator wherever the decision depends on protocol semantics. Verify actual outcomes in the execution path when a pre-call check cannot establish them.

Keep the existing `processor(address[],uint256[],bytes[])` entry point. This proposal changes how the vault authorizes its outgoing calls. It does not change deposits, share pricing, accounting or withdrawal rights.

[Research overview](research/README.md) · [Call explorer](https://yieldnest-vault-call-explorer.calmradish.chatgpt.site/) · [Call signatures](research/calls.md) · [Lending examples](research/lending-calls.md)

[YieldNest migration checklist](compatibility.md) · [Proof-based alternatives](research/proofs.md)

## Why this scope

The December 8–14 sample contained 13,967 instructions in 3,921 successful management batches across 63 active vaults. Most instructions expose fixed fields. A substantial share of batches also contain at least one operation that requires deeper decoding.

| Observed instruction shape | IPOR | Veda | Total | Share |
|---|---:|---:|---:|---:|
| Exact fixed layout | 7,278 | 4,989 | 12,267 | 87.8% |
| Swapper or router payload | 1,037 | 339 | 1,376 | 9.9% |
| Flash loan with callback data | 146 | 0 | 146 | 1.0% |
| Other complex or non-exact payload | 16 | 162 | 178 | 1.3% |

**Only 2,335 batches (59.6%) consisted entirely of fixed layouts.** Adding parsers for the sampled swapper and router families would bring another 1,270 batches within structural reach. That makes swaps the first specialized integration to prioritize.

These counts describe what can be decoded. They cannot establish which calls are safe to approve. For example, 909 fixed-layout HyperCore orders came from a single vault. A word check can identify the market. Evaluating the resulting position requires the current position and the market's sizing conventions.

<details>
<summary>How to reproduce the classification</summary>

Use the [call archive](research/calls.zip) and select the `ipor` and `veda` groups in `all-calls.csv`. Count a row as fixed if `abi_match == exact` and the candidate signature contains no array, dynamic `bytes` or `string`. This conservative classification excludes even fixed arrays. For the remaining rows, identify modules containing `Swapper` or selector `0x3593564c`, then modules containing `Flashloan`, then the remainder. Group batches by chain, transaction, log index and vault. Count nested IPOR instructions separately within their parent batch. The wider dataset including supplemental deployments has 14,663 fixed rows out of 17,454 (84.0%).

IPOR counts fuse instructions, including 925 callback instructions. Veda counts manager targets. A fuse may perform multiple downstream calls. Candidate signatures, observed arguments and successful execution do not establish the permissions configured on a deployment. See the [study methodology](research/README.md).

</details>

## Authorization model

Today [BaseVault.processor](https://github.com/yieldnest/yieldnest-vault/blob/afa6adf99dca87091c9521691274e074252c7822/src/BaseVault.sol) checks `PROCESSOR_ROLE`. [VaultLib.processor](https://github.com/yieldnest/yieldnest-vault/blob/afa6adf99dca87091c9521691274e074252c7822/src/library/VaultLib.sol) checks and executes each call in sequence. [Guard.validateCall](https://github.com/yieldnest/yieldnest-vault/blob/afa6adf99dca87091c9521691274e074252c7822/src/module/Guard.sol) looks up a shared rule by target and selector. Its generic loop checks addresses. A configured [IValidator](https://github.com/yieldnest/yieldnest-vault/blob/afa6adf99dca87091c9521691274e074252c7822/src/interface/IValidator.sol) takes over the entire parameter check.

Under V2, **every configured check must pass**. A validator can narrow the permission granted by the generic rule. It cannot grant an inactive selector, override a denied parameter or raise the ETH cap.

| Decision | Proposed rule |
|---|---|
| Who can submit a batch? | Require the existing processor role and an active policy assigned to the authenticated caller. |
| Where can it call? | Look up one active rule by policy ID, exact target and four-byte selector. |
| How much ETH can it send? | Require `value <= maxValue` in wei. Default to zero. This cap applies per call. |
| What arguments can it pass? | Enforce the configured ABI layout and all word predicates. |
| What else must hold? | Run any required validator before the call and any required settlement check at its defined boundary. |

Use the caller authenticated by the vault. If a Safe or keeper contract submits the batch, that contract is the strategist. Distinguishing its underlying signers would require a separate authenticated identity mechanism. Never accept a strategist supplied in the action payload.

### Suggested data model

Illustrative Solidity types for review. Keep these separate from the existing [IVault storage types](https://github.com/yieldnest/yieldnest-vault/blob/afa6adf99dca87091c9521691274e074252c7822/src/interface/IVault.sol).

```solidity
enum Operator { ANY, EQ, IN, RANGE, SELF }
enum Layout { STATIC, CUSTOM }

struct ParamRuleV2 {
    uint16 wordIndex;
    Operator op;
    bytes32 lower; // EQ constant or inclusive minimum
    bytes32 upper; // inclusive maximum
    bytes32 setId; // IN only
}

struct FunctionRuleV2 {
    bool active;
    Layout layout;
    uint16 expectedWords;
    uint256 maxValue;
    ParamRuleV2[] params;
    address validator;
}

struct PolicyStorageV2 {
    bool enabled;
    mapping(address => bytes32) policyOf;
    mapping(bytes32 => bool) activePolicy;
    mapping(bytes32 => mapping(address => mapping(bytes4 => FunctionRuleV2))) rules;
    mapping(bytes32 => mapping(bytes32 => bool)) member;
}
```

Reserve policy ID zero for unassigned callers. Several callers can share a policy. Removing one assignment leaves the other callers intact. Changes to a shared set affect every referencing rule, so configuration tooling should list those rules before approval.

### Five operators

Word zero starts immediately after the selector. Read word `i` from bytes `[4 + 32*i, 4 + 32*(i+1))`. The configuration builder derives indices from a reviewed ABI and encodes constants in their canonical ABI representation.

| Operator | Pass condition | Common use |
|---|---|---|
| `ANY` | Explicitly accept any word | Unrestricted referral code |
| `EQ(x)` | Entire word equals `x` | Mode, boolean, fixed recipient |
| `IN(setId)` | Entire word belongs to a named set | Spenders, market IDs, token addresses |
| `RANGE(lo, hi)` | Unsigned value is between the inclusive bounds | Token amounts, deadlines with absolute bounds |
| `SELF` | Entire word is the ABI-encoded vault address | Receiver, owner, beneficiary |

Use `EQ` or `IN` for signed constants. Signed ranges, price ratios, relative deadlines and arithmetic between words belong in validators. Token amounts use the token's smallest unit. A shared raw number rarely expresses the same economic limit across assets.

**Static layout.** Require exactly `4 + 32 * expectedWords` bytes and exactly one explicit predicate per word, including `ANY`. Reject duplicates, gaps, out-of-bounds indices, inverted ranges and invalid operator configuration when installing a rule. A zero-argument function has zero words. Static tuples flatten into consecutive words. Exact length alone cannot establish ABI types, so the builder must check the target ABI and record its signature. An empty set grants nothing.

**Custom layout.** Require a deployed validator. Define `expectedWords` as the minimum ABI head length. Generic predicates may constrain known static head fields. The validator must decode the entire call, verify offsets and lengths, enforce any suffix convention, and check every embedded command and destination. Treat unknown layouts as denied. Never interpret a dynamic offset as the protected value.

## Example policies

The following notation is documentation shorthand for rule configuration. There is no on-chain policy interpreter. All amounts are illustrative. Assume a six-decimal USDC asset and zero native value unless specified.

| Target and signature | Predicates in ABI order | Additional checks where required |
|---|---|---|
| USDC · `approve(address,uint256)` | `IN(spenders)`, `RANGE(0, 1000000e6)` | Check token return semantics and residual allowance. Zero permits a reset. |
| Approved share vault · `deposit(uint256,address)` | `RANGE(1, 1000000e6)`, `SELF` | Measure shares received if minimum output matters. |
| Approved share vault · `withdraw(uint256,address,address)` | `ANY`, `SELF`, `SELF` | Bound shares burned if the mandate limits exit cost. |
| Aave pool · `supply(address,uint256,address,uint16)` | `EQ(USDC)`, `RANGE(1, 1000000e6)`, `SELF`, `EQ(0)` | Check resulting allocation where capped. |
| Aave pool · `borrow(address,uint256,uint256,uint16,address)` | `EQ(USDC)`, `RANGE(1, 100000e6)`, `EQ(2)`, `EQ(0)`, `SELF` | Require an approved debt market and verify the resulting health factor. |
| Router · `execute(bytes,bytes[],uint256)` | Custom layout, three head words | Decode the command stream, bound deadline, restrict recipients and verify settlement. |

### Two curators, one vault

A liquidity curator can deposit into a designated lending vault and withdraw back to YieldNest. A leveraged curator shares those permissions and can also borrow USDC from Aave. Give them different policy IDs. Only the leveraged policy has a borrow rule.

A 50,000 USDC borrow to the vault passes the leveraged curator's word checks. The same calldata from the liquidity curator fails at rule lookup. A borrow on behalf of another address fails `SELF`. Two individually valid borrows can exceed a portfolio ceiling, so enforce total debt against live state at the appropriate settlement boundary.

### When individual allowlists are insufficient

Suppose only the pairs `(USDC, Aave)` and `(WETH, Morpho)` are approved. Checking token and spender independently would allow both unintended combinations. For ERC-20 approvals, use a different spender set on each token target. For correlated fields inside one call, use a validator that checks membership of `keccak256(abi.encode(fieldA, fieldB))`.

A direct Morpho Blue integration should verify the complete market tuple. An IPOR fuse accepting an existing `bytes32` market ID can use `IN` directly. These are different interfaces even when they represent the same economic action.

## Execution and settlement

1. Authenticate the processor, resolve its policy and require equal array lengths.
2. Immediately before each call, enforce its generic rule and run its validator against current state. Reject calldata shorter than four bytes. Keep native transfers without selectors out of the initial V2 scope.
3. Where settlement is required, snapshot the relevant balances or positions before execution. Bind the check to the approved rule or execution path so callers cannot omit it.
4. Execute the existing vault-originated external call. Revert on failure. Handle token-specific return values where a successful EVM call can still report failure.
5. Check the observed outcome after the call or at the end of the atomic batch as specified by the policy. A failed check reverts the entire batch.

The existing `IValidator.validate(target, value, data)` is a pre-call view. It can read live state, but it cannot observe the result of a future call. Existing validators can be reused where the vault identity and call arguments suffice. A caller-aware validator would need a versioned interface that receives the authenticated strategist and policy ID from the vault.

| Integration | Before execution | At settlement |
|---|---|---|
| Swap | Restrict route, token pair, amounts, recipients and oracle freshness | Compare actual output with actual input using normalized prices and the permitted loss. |
| Leveraged lending | Check market, assets and permitted debt operation | Verify health factor and exposure across every affected market after repayment. |
| Flash loan | Authenticate lender and callback context, bind callback payload to the authorized plan | Confirm repayment and final balances before accepting the batch. |
| HyperCore orders | Check market grant, lot size, order notional and current position | Distinguish order submission from asynchronous fills. Define separate reconciliation and outstanding-order limits. |

An end-of-batch check cannot protect unsafe intermediate actions by itself. Keep destination and recipient restrictions on every call. A per-call maximum also cannot enforce a daily spending budget. That requires persistent accounting.

## Migration and rollout

Use a fresh ERC-7201 namespace. Preserve existing storage, initializers, rule getters and legacy validator behavior. Keep the existing processor manager role responsible for policy changes. Emit events for assignments, rule updates, set membership changes, policy activation and the vault-wide switch. Expose read methods that let operators reconstruct the effective rule for a strategist.

1. **Inventory.** Export existing rules, role holders, hooks and automation contracts that call the processor. Record target ABI, selector, payable behavior, units and required outcomes.
2. **Stage.** Upgrade with V2 disabled. Configure policies and sets without changing live authorization. Test each caller's actions on a fork, including legitimate unwinds.
3. **Activate.** Switch the whole vault to V2 atomically after review. Missing assignments and missing rules must deny execution. Never fall back to a legacy permission after a V2 denial.
4. **Operate.** Revoke a strategist by clearing its assignment and removing its processor role. Review shared-set changes and validator upgrades like permission changes. Define governance recovery before rollout, including how to avoid reactivating stale legacy grants.

### Delivery sequence and acceptance tests

| Phase | Deliverable | Required evidence |
|---|---|---|
| 1 | Static rules, policy assignments, shared sets and additive pre-call validators | Legacy behavior survives upgrade. Two callers have distinct permissions. Revocation works. Boundary values, malformed lengths, missing rules, empty sets and denied validators behave as specified. |
| 2 | Router validation and measured settlement | Reject unauthorized nested actions, stale prices and insufficient output. A failed final check rolls back earlier calls. |
| 3 | Lending, callbacks and specialized mandates as needed | Validate final exposure across a batch, callback identity and recovery paths. Test position reductions separately from risk increases. |

Keep operations that depend on unfinished settlement checks disabled under V2. Before implementation, decide how the vault binds settlement checks to a batch, how policy changes during execution are prevented, and which legacy native-transfer or callback paths need dedicated support.

Defer generic condition trees, arbitrary arithmetic, Merkle permissions, proof verification and rolling budgets until a concrete mandate justifies them. Promote a specialized check into Guard only when multiple integrations need the same semantics and tests can establish them independently of protocol state.
