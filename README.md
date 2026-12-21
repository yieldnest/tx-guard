# YieldNest Tx Guard

Proposed transaction policies for vault curators. Guard checks who may call a target and what arguments they can supply. Protocol validators and settlement checks cover risks such as slippage and debt exposure.

**Status** — design and research only. This repository contains no deployed or executable guard contracts.

| Start here | What you'll find |
|---|---|
| [Guard V2 specification](docs/specification.md) | Five parameter operators, strategist policies, examples and acceptance tests |
| [YieldNest compatibility](docs/compatibility.md) | Current processor behavior, migration rules and release checks |
| [Production study](docs/research/README.md) | IPOR and Veda activity, methodology and datasets |
| [Call explorer](https://yieldnest-vault-call-explorer.calmradish.chatgpt.site/) | Search calls, selectors, arguments and raw calldata |
| [Proof-based alternatives](docs/research/proofs.md) | Where Merkle or validity proofs could fit |

The [December 2026 study](docs/research/results.md) found fixed ABI layouts in 87.8% of sampled instructions but only 59.6% of complete batches. These figures measure decoding complexity. They do not establish which transactions are safe to approve.
