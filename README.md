# YieldNest Tx Guard

Proposed transaction policies for vault curators. Guard checks who may call a target and what arguments they can supply. Protocol validators and settlement checks cover risks such as slippage and debt exposure.

**Status** — Guard V2 is a design proposal. The [Euler rate example](examples/euler/README.md) includes an experimental RISC Zero verifier integration and local tests.

| Start here | What you'll find |
|---|---|
| [Guard V2 specification](docs/specification.md) | Five parameter operators, strategist policies, examples and acceptance tests |
| [YieldNest compatibility](docs/compatibility.md) | Current processor behavior, migration rules and release checks |
| [Transaction authorization across eight systems](docs/research/vault-architectures.md) | Caller permissions, calldata checks, workflows and settlement |
| [Production study](docs/research/README.md) | IPOR and Veda activity, methodology and datasets |
| [Call explorer](https://yieldnest-vault-call-explorer.calmradish.chatgpt.site/) | Search calls, selectors, arguments and raw calldata |
| [Proof-based alternatives](docs/research/proofs.md) | Where Merkle or validity proofs could fit |
| [Portfolio mandates and ZK proofs](docs/research/portfolio-proofs.md) | Strategy limits, volume accounting, data ingestion and a first prototype |

The [December 2026 study](docs/research/results.md) found fixed ABI layouts in 87.8% of sampled instructions but only 59.6% of complete batches. These figures measure decoding complexity. They do not establish which transactions are safe to approve.

## Run the Guard prototype

The [mini vault test](test/defisaver/Guard.t.sol) builds the ERC-4626 action and logger from the pinned DeFi Saver submodule. Foundry selects Solidity 0.8.24 for this test and 0.8.28 for the Euler examples.

```sh
git submodule update --init lib/defisaver
forge test
```
