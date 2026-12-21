# All observed vault instructions · December 8–14, 2026 UTC

[Open the offline explorer](calls.html) · [CSV archive with calldata](calls.zip) · [Lending traces](lending-calls.md) · [Methodology](README.md)

The primary sample comprises 13,967 instructions in 3,921 successful batches. IPOR includes 7,552 outer fuse instructions and 925 nested Morpho callback actions. Veda includes 5,490 manager targets. These are instructions inside the batches. An instruction can invoke several contracts or return early. The [lending examples](lending-calls.md) illustrate that distinction.

IPOR enters through `execute((address,bytes)[])` (0xbaae8abf). Veda uses `manageVaultWithMerkleVerification(bytes32[][],address[],address[],bytes[],uint256[])` (0x244b0f6a). A wrapper can embed either payload. IPOR rows retain the fuse name because different operations share a selector. Veda rows aggregate by selector. Batches and vaults can occur in multiple rows.

Signatures are candidates. Each resolved selector matched the first four bytes of Keccak-256 of the displayed signature. ABI arguments re-encoded exactly for all primary instructions except eight Veda inputs with trailing bytes, preserved in raw calldata. A match does not establish semantic intent. For two unregistered IPOR selectors, 0x03388024 and 0x17e287b6, tuple layouts are inferred from the payload and selector. Other previously unnamed primary signatures were matched to the [IPOR source](https://github.com/IPOR-Labs/ipor-fusion/tree/4c880218ce363033d52d0544d51cb4308f84a67f/contracts/fuses).

The two supplemental groups include 3,487 decoded instructions outside the primary lists. Fifteen of those have unresolved selectors. Another 87 instructions in opaque batches have event counts only. See [batches.csv](batches.csv). Open calls.html locally in a modern browser to search for a transaction, select a row and inspect the actual arguments and bytes.

## IPOR Fusion

| Module | Selector | Candidate signature | Calls | In callbacks | Batches | Vaults |
|---|---|---|---:|---:|---:|---:|
| SupplyFuseErc4626Market1 | `0x41b11ae7` | `enter((address,uint256,uint256))` | 1187 | 0 | 1187 | 10 |
| SwapFuseUniversalTokenSwapper | `0x950ca9fa` | `enter((address,address,uint256,(address[],bytes[])))` | 982 | 50 | 969 | 10 |
| SupplyFuseMorpho | `0xbf1c77ee` | `exit((bytes32,uint256))` | 982 | 0 | 838 | 8 |
| HyperCoreMultiMarketOrderFuse | `0x7b91322b` | `enter((uint32,bool,uint64,uint64,bool,uint8,uint128))` | 909 | 0 | 909 | 1 |
| SupplyFuseMorpho | `0x11802451` | `enter((bytes32,uint256))` | 551 | 0 | 250 | 8 |
| SupplyFuseMorphoLiquidityInMarkets | `0xbf1c77ee` | `exit((bytes32,uint256))` | 437 | 0 | 150 | 3 |
| BorrowFuseAaveV4 | `0x53116237` | `enter((address,address,uint256,uint256,uint256))` | 427 | 7 | 426 | 13 |
| SupplyFuseAaveV4 | `0x53116237` | `enter((address,address,uint256,uint256,uint256))` | 424 | 7 | 423 | 9 |
| CollateralFuseAaveV4 | `0xd5ee7916` | `enter((address,uint256))` | 424 | 7 | 423 | 9 |
| SupplyFuseMorphoLiquidityInMarkets | `0x11802451` | `enter((bytes32,uint256))` | 370 | 0 | 151 | 4 |
| SupplyFuseErc4626Market1 | `0x73ed602f` | `exit((address,uint256,uint256,uint256))` | 192 | 0 | 192 | 6 |
| FlashloanFuseMorpho | `0xedc3c229` | `enter((address,uint256,bytes))` | 146 | 0 | 146 | 8 |
| BorrowFuseAaveV4 | `0xcb31f06a` | `exit((address,address,uint256,uint256,uint256))` | 141 | 8 | 139 | 12 |
| CollateralFuseMorpho | `0xbf1c77ee` | `exit((bytes32,uint256))` | 138 | 125 | 120 | 8 |
| BorrowFuseMorpho | `0xf25b9658` | `exit((bytes32,uint256,uint256))` | 107 | 103 | 96 | 10 |
| SupplyFuseAaveV4 | `0xcb31f06a` | `exit((address,address,uint256,uint256,uint256))` | 105 | 8 | 103 | 9 |
| CollateralFuseMorpho | `0x11802451` | `enter((bytes32,uint256))` | 103 | 80 | 95 | 11 |
| SupplyFuseEulerV2 | `0xa1572961` | `enter((address,uint256,bytes1))` | 85 | 40 | 77 | 5 |
| BorrowFuseMorpho | `0x6f761f69` | `enter((bytes32,uint256,uint256))` | 80 | 71 | 74 | 11 |
| SupplyFuseAaveV3 | `0x41b11ae7` | `enter((address,uint256,uint256))` | 68 | 56 | 68 | 10 |
| BorrowFuseAaveV3 | `0xd5ee7916` | `enter((address,uint256))` | 59 | 56 | 59 | 4 |
| SupplyFuseAaveV3 | `0x92876ac8` | `exit((address,uint256))` | 58 | 48 | 58 | 8 |
| BorrowFuseAaveV3 | `0x92876ac8` | `exit((address,uint256))` | 56 | 47 | 56 | 5 |
| SwapFuseUniversalTokenSwapperEth | `0x44ce06fa` | `enter((address,address,uint256,(address[],bytes[],uint256[],address[])))` | 44 | 44 | 44 | 2 |
| SupplyFuseEulerV2 | `0xe2527de9` | `exit((address,uint256,bytes1))` | 41 | 39 | 40 | 4 |
| CollateralFuseEulerV2 | `0x8653ba01` | `enter((address,bytes1))` | 40 | 40 | 38 | 2 |
| SupplyFuseErc4626Market1 | `0x92876ac8` | `exit((address,uint256))` | 33 | 8 | 33 | 7 |
| SupplyFuseErc4626Market1 | `0xd5ee7916` | `enter((address,uint256))` | 26 | 7 | 26 | 6 |
| BurnRequestFeeFuseV2 | `0x9988a9ca` | `enter((uint256))` | 21 | 0 | 21 | 4 |
| SupplyFuseErc4626Market3 | `0x92876ac8` | `exit((address,uint256))` | 20 | 8 | 20 | 2 |
| SupplyFuseErc4626Market3 | `0xd5ee7916` | `enter((address,uint256))` | 17 | 7 | 17 | 2 |
| HyperCoreSendFuse | `0x882bb329` | `enterSendAsset((address,uint32,uint32,uint64,uint64))` | 15 | 0 | 15 | 3 |
| SupplyFuseErc4626Market1 | `0x8467bd30` | `exit((address,uint256,uint256))` | 14 | 0 | 14 | 4 |
| BorrowFuseEulerV2 | `0xe2527de9` | `exit((address,uint256,bytes1))` | 14 | 14 | 14 | 2 |
| Unknown | `0xb871f74b` | `enter((uint256,uint256,uint256))` | 12 | 0 | 12 | 1 |
| ControllerFuseEulerV2 | `0x8653ba01` | `enter((address,bytes1))` | 12 | 12 | 12 | 2 |
| BorrowFuseEulerV2 | `0xa1572961` | `enter((address,uint256,bytes1))` | 12 | 12 | 12 | 2 |
| HyperCoreDepositFuse | `0x8ccc0e0e` | `enter((uint64,uint256))` | 10 | 0 | 10 | 2 |
| Unknown | `0x17e287b6` | `exit((uint64))` | 10 | 0 | 10 | 1 |
| Unknown | `0x9988a9ca` | `enter((uint256))` | 10 | 0 | 10 | 1 |
| HyperCoreOrderFuse | `0x7b91322b` | `enter((uint32,bool,uint64,uint64,bool,uint8,uint128))` | 9 | 0 | 9 | 2 |
| CcipCrosschainSupplyFuse | `0x63c30bbb` | `enter((address,address,uint256,uint256,uint256,address,uint256,uint256))` | 9 | 0 | 9 | 1 |
| CcipCrosschainCommandFuse | `0x9414ef9a` | `enter((uint8,address,uint256,(uint64,address,address,uint96,uint96,uint256,bool),address[],bool,bool,(bytes32,uint64,uint64,uint8,uint64,bytes),uint256,address,uint256))` | 9 | 0 | 9 | 1 |
| Unknown | `0x9a0de4a9` | `exit((uint256,uint256,uint256))` | 8 | 0 | 8 | 1 |
| UniversalTokenSwapperEthFuseV2 | `0x8f605271` | `enter((address,address,uint256,uint256,(address[],bytes[],uint256[],address[])))` | 7 | 7 | 7 | 1 |
| SupplyFuseCompoundV3Usdc | `0x92876ac8` | `exit((address,uint256))` | 5 | 0 | 5 | 2 |
| SparkLendSupplyFuse | `0x41b11ae7` | `enter((address,uint256,uint256))` | 5 | 5 | 5 | 1 |
| SparkLendBorrowFuse | `0xd5ee7916` | `enter((address,uint256))` | 5 | 5 | 5 | 1 |
| Unknown | `0x03388024` | `enter((uint32,bool,uint64,uint64,uint128))` | 4 | 0 | 4 | 1 |
| HyperCoreMarginFuse | `0x00e4ecf2` | `enter((uint64,bool))` | 4 | 0 | 4 | 1 |
| SupplyFuseErc4626Market2 | `0xd5ee7916` | `enter((address,uint256))` | 3 | 0 | 3 | 2 |
| Unknown | `0xe97dcb62` | `enter()` | 3 | 0 | 3 | 1 |
| CollectFuseUniswapV4 | `0xdd15f123` | `enter((uint256[]))` | 3 | 0 | 3 | 1 |
| UniversalTokenSwapperFuseV2 | `0xc674d752` | `enter((address,address,uint256,uint256,(address[],bytes[])))` | 2 | 0 | 2 | 1 |
| UniversalTokenSwapperFuse | `0xc674d752` | `enter((address,address,uint256,uint256,(address[],bytes[])))` | 2 | 0 | 2 | 1 |
| SupplyFuseErc4626Market2 | `0x92876ac8` | `exit((address,uint256))` | 2 | 0 | 2 | 2 |
| Unknown | `0xd5ee7916` | `enter((address,uint256))` | 2 | 0 | 1 | 1 |
| ModifyPositionFuseUniswapV4 | `0x4e464b18` | `enter((uint256,uint256,uint256,uint256,uint256,bytes,uint256))` | 2 | 0 | 2 | 1 |
| SparkLendBorrowFuse | `0x92876ac8` | `exit((address,uint256))` | 2 | 2 | 2 | 1 |
| SparkLendSupplyFuse | `0x92876ac8` | `exit((address,uint256))` | 2 | 2 | 2 | 1 |
| ExternalStateOperationFuse | `0x3a5a6226` | `enter((address,uint256,address,(address,bytes)[]))` | 1 | 0 | 1 | 1 |
| SupplyFuseErc4626Market5 | `0x41b11ae7` | `enter((address,uint256,uint256))` | 1 | 0 | 1 | 1 |
| ExternalStateOperationFuse | `0xf0791d5c` | `createExecutor()` | 1 | 0 | 1 | 1 |
| ExternalStateOperationFuse | `0x227e58ab` | `exit((address,uint256,address,(address,bytes)[]))` | 1 | 0 | 1 | 1 |
| SupplyFuseErc4626Market5 | `0x8467bd30` | `exit((address,uint256,uint256))` | 1 | 0 | 1 | 1 |
| SupplyFuseErc4626Market3 | `0x41b11ae7` | `enter((address,uint256,uint256))` | 1 | 0 | 1 | 1 |
| SupplyFuseCompoundV3Usdc | `0xd5ee7916` | `enter((address,uint256))` | 1 | 0 | 1 | 1 |

## Veda BoringVault

| Module | Selector | Candidate signature | Calls | In callbacks | Batches | Vaults |
|---|---|---|---:|---:|---:|---:|
| Target | `0x095ea7b3` | `approve(address,uint256)` | 2736 | 0 | 561 | 15 |
| Target | `0xb460af94` | `withdraw(uint256,address,address)` | 966 | 0 | 402 | 4 |
| Target | `0x6e553f65` | `deposit(uint256,address)` | 369 | 0 | 364 | 3 |
| Target | `0x3593564c` | `execute(bytes,bytes[],uint256)` | 339 | 0 | 339 | 1 |
| Target | `0x87517c45` | `approve(address,address,uint160,uint48)` | 334 | 0 | 334 | 1 |
| Target | `0x617ba037` | `supply(address,uint256,address,uint16)` | 244 | 0 | 244 | 3 |
| Target | `0x69328dec` | `withdraw(address,uint256,address)` | 153 | 0 | 153 | 5 |
| Target | `0x57ecfd28` | `receiveMessage(bytes,bytes)` | 103 | 0 | 103 | 4 |
| Target | `0x8e0250ee` | `depositForBurn(uint256,uint32,bytes32,address,bytes32,uint256,uint32)` | 102 | 0 | 102 | 4 |
| Target | `0x0efe6a8b` | `deposit(address,uint256,uint256)` | 24 | 0 | 24 | 1 |
| Target | `0xc7c7f5b3` | `send((uint32,bytes32,uint256,uint256,bytes,bytes,bytes),(uint256,uint256),address)` | 18 | 0 | 18 | 4 |
| Target | `0x05921740` | `bridge(uint96,address,bytes,address,uint256)` | 16 | 0 | 16 | 2 |
| Target | `0x2e1a7d4d` | `withdraw(uint256)` | 10 | 0 | 10 | 3 |
| Target | `0x9d574420` | `bulkDeposit(address,uint256,uint256,address)` | 9 | 0 | 9 | 3 |
| Target | `0x15a0ea6a` | `claimFees(address)` | 9 | 0 | 9 | 9 |
| Target | `0xba087652` | `redeem(uint256,address,address)` | 6 | 0 | 6 | 2 |
| Target | `0xd0e30db0` | `deposit()` | 6 | 0 | 6 | 3 |
| Target | `0x71ee95c0` | `claim(address[],address[],uint256[],bytes32[][])` | 5 | 0 | 5 | 1 |
| Target | `0xa9059cbb` | `transfer(address,uint256)` | 4 | 0 | 3 | 1 |
| Target | `0x573ade81` | `repay(address,uint256,uint256,address)` | 3 | 0 | 3 | 1 |
| Target | `0x20b76e81` | `repay((address,address,address,address,uint256),uint256,uint256,address,bytes)` | 2 | 0 | 2 | 1 |
| Target | `0xf1c20222` | `swap(((address,address),address,address,bytes,uint256,address))` | 2 | 0 | 2 | 1 |
| Target | `0x3e64ce99` | `bulkWithdraw(address,uint256,uint256,address)` | 2 | 0 | 2 | 1 |
| Target | `0x0c49ccbe` | `decreaseLiquidity((uint256,uint128,uint256,uint256,uint256))` | 2 | 0 | 1 | 1 |
| Target | `0xfc6f7865` | `collect((uint256,address,uint128,uint128))` | 2 | 0 | 1 | 1 |
| Target | `0x42966c68` | `burn(uint256)` | 2 | 0 | 1 | 1 |
| Target | `0x88316456` | `mint((address,address,uint24,int24,int24,uint256,uint256,uint256,uint256,address,uint256))` | 2 | 0 | 1 | 1 |
| Target | `0xea598cb0` | `wrap(uint256)` | 2 | 0 | 2 | 1 |
| Target | `0x8b6099db` | `deposit(address,uint256,uint256,address)` | 2 | 0 | 2 | 1 |
| Target | `0x83031c41` | `deposit(bytes32,bytes32,uint64)` | 2 | 0 | 2 | 1 |
| Target | `0xd2ce7d65` | `outboundTransfer(address,address,uint256,uint256,uint256,bytes)` | 2 | 0 | 2 | 1 |
| Target | `0x6e6e8a6a` | `unsafeCreateRetryableTicket(address,uint256,uint256,address,address,uint256,uint256,bytes)` | 2 | 0 | 2 | 1 |
| Target | `0x96f4e9f9` | `ccipSend(uint64,(bytes,bytes,(address,uint256)[],address,bytes))` | 2 | 0 | 2 | 1 |
| Target | `0x8720316d` | `withdrawCollateral((address,address,address,address,uint256),uint256,address,address)` | 1 | 0 | 1 | 1 |
| Target | `0xaa2f892d` | `requestRedeem(uint256)` | 1 | 0 | 1 | 1 |
| Target | `0xa415bcad` | `borrow(address,uint256,uint256,uint16,address)` | 1 | 0 | 1 | 1 |
| Target | `0x238d6579` | `supplyCollateral((address,address,address,address,uint256),uint256,address,bytes)` | 1 | 0 | 1 | 1 |
| Target | `0x50d8cd4b` | `borrow((address,address,address,address,uint256),uint256,uint256,address,address)` | 1 | 0 | 1 | 1 |
| Target | `0xe5ce314c` | `depositWETHForWeETH(uint256,address)` | 1 | 0 | 1 | 1 |
| Target | `0x3b635ce4` | `swap((address,uint256,address,address,uint256,uint256,address),bytes,address,uint32)` | 1 | 0 | 1 | 1 |
| Target | `0xbfc2d46a` | `redeemRequest(address,uint256)` | 1 | 0 | 1 | 1 |

## Additional IPOR-style deployments

| Module | Selector | Candidate signature | Calls | In callbacks | Batches | Vaults |
|---|---|---|---:|---:|---:|---:|
| Unknown | `0x454dab23` | `MARKET_ID()` | 119 | 0 | 105 | 7 |
| Unknown | `0x9414ef9a` | `enter((uint8,address,uint256,(uint64,address,address,uint96,uint96,uint256,bool),address[],bool,bool,(bytes32,uint64,uint64,uint8,uint64,bytes),uint256,address,uint256))` | 46 | 0 | 46 | 7 |
| Unknown | `0x882bb329` | `enterSendAsset((address,uint32,uint32,uint64,uint64))` | 38 | 0 | 38 | 7 |
| Unknown | `0x8ccc0e0e` | `enter((uint64,uint256))` | 26 | 0 | 26 | 7 |
| Unknown | `0x63c30bbb` | `enter((address,address,uint256,uint256,uint256,address,uint256,uint256))` | 21 | 0 | 21 | 7 |
| Unknown | `0xa1572961` | `enter((address,uint256,bytes1))` | 21 | 0 | 21 | 7 |
| Unknown | `0xd5ee7916` | `enter((address,uint256))` | 19 | 0 | 19 | 5 |
| Unknown | `0x41b11ae7` | `enter((address,uint256,uint256))` | 16 | 0 | 11 | 5 |
| Unknown | `0x44ce06fa` | `enter((address,address,uint256,(address[],bytes[],uint256[],address[])))` | 15 | 0 | 15 | 7 |
| Unknown | `0x7b91322b` | `enter((uint32,bool,uint64,uint64,bool,uint8,uint128))` | 14 | 0 | 14 | 7 |
| Unknown | `0x73ed602f` | `exit((address,uint256,uint256,uint256))` | 14 | 0 | 14 | 7 |
| Unknown | `0x92876ac8` | `exit((address,uint256))` | 13 | 0 | 13 | 1 |
| Unknown | `0x197a393e` | `unresolved` | 4 | 0 | 4 | 4 |
| ExternalStateOperationFuse | `0x3a5a6226` | `enter((address,uint256,address,(address,bytes)[]))` | 3 | 0 | 3 | 2 |
| ExternalStateOperationFuse | `0xf0791d5c` | `createExecutor()` | 2 | 0 | 2 | 2 |
| SupplyFuseAaveV4 | `0x53116237` | `enter((address,address,uint256,uint256,uint256))` | 1 | 0 | 1 | 1 |
| CollateralFuseAaveV4 | `0xd5ee7916` | `enter((address,uint256))` | 1 | 0 | 1 | 1 |
| BorrowFuseAaveV4 | `0x53116237` | `enter((address,address,uint256,uint256,uint256))` | 1 | 0 | 1 | 1 |
| Unknown | `0xe2527de9` | `exit((address,uint256,bytes1))` | 1 | 0 | 1 | 1 |
| Unknown | `0x9988a9ca` | `enter((uint256))` | 1 | 0 | 1 | 1 |
| Unknown | `0xfba2df16` | `unresolved` | 1 | 0 | 1 | 1 |

## Additional BoringVault-style deployments

| Module | Selector | Candidate signature | Calls | In callbacks | Batches | Vaults |
|---|---|---|---:|---:|---:|---:|
| Target | `0x095ea7b3` | `approve(address,uint256)` | 925 | 0 | 881 | 54 |
| Target | `0x6e553f65` | `deposit(uint256,address)` | 259 | 0 | 259 | 14 |
| Target | `0xd9fe0258` | `executePendingOrders((address,bytes32[],uint256[])[])` | 239 | 0 | 239 | 3 |
| Target | `0x71ee95c0` | `claim(address[],address[],uint256[],bytes32[][])` | 230 | 0 | 230 | 11 |
| Target | `0xb460af94` | `withdraw(uint256,address,address)` | 195 | 0 | 195 | 16 |
| Target | `0x337c5c9d` | `sendTo(address,uint256,uint16,bytes32,uint64)` | 178 | 0 | 178 | 3 |
| Target | `0xf0f6381d` | `completeSend(bytes,bytes,bytes,uint128,uint64)` | 178 | 0 | 178 | 3 |
| Target | `0xc25813aa` | `dispatch(uint256[],uint256[],uint128[],int24[3][],bool,uint256)` | 163 | 0 | 163 | 4 |
| Target | `0xa9059cbb` | `transfer(address,uint256)` | 110 | 0 | 96 | 12 |
| Target | `0x69328dec` | `withdraw(address,uint256,address)` | 53 | 0 | 53 | 4 |
| Target | `0xc7c7f5b3` | `send((uint32,bytes32,uint256,uint256,bytes,bytes,bytes),(uint256,uint256),address)` | 51 | 0 | 51 | 8 |
| Target | `0x8e0250ee` | `depositForBurn(uint256,uint32,bytes32,address,bytes32,uint256,uint32)` | 40 | 0 | 40 | 11 |
| Target | `0x0efe6a8b` | `deposit(address,uint256,uint256)` | 40 | 0 | 40 | 3 |
| Target | `0x244b0f6a` | `manageVaultWithMerkleVerification(bytes32[][],address[],address[],bytes[],uint256[])` | 32 | 0 | 32 | 1 |
| Target | `0x780c5acf` | `crossChainTransfer(bytes32,uint256,uint32,bytes,bytes32,uint32,(bytes,address),bool,bytes)` | 29 | 0 | 29 | 2 |
| Target | `0x93ae8809` | `swap(uint256,uint256,address,address)` | 28 | 0 | 28 | 2 |
| Target | `0x7d41c86e` | `requestRedeem(uint256,address,address)` | 27 | 0 | 27 | 13 |
| Target | `0x573ade81` | `repay(address,uint256,uint256,address)` | 21 | 0 | 21 | 2 |
| Target | `0xf1c20222` | `swap(((address,address),address,address,bytes,uint256,address))` | 18 | 0 | 18 | 3 |
| Target | `0xe21fd0e9` | `swap((address,address,bytes,(address,address,address[],uint256[],address[],uint256[],address,uint256,uint256,uint256,bytes),bytes))` | 17 | 0 | 17 | 1 |
| Target | `0x2668dfaa` | `swapIn(bool,uint256,uint256,address)` | 15 | 0 | 15 | 1 |
| Target | `0x15a0ea6a` | `claimFees(address)` | 14 | 0 | 14 | 7 |
| Target | `0xb5c5f672` | `withdraw(address,uint256,uint256)` | 14 | 0 | 14 | 1 |
| Target | `0x87517c45` | `approve(address,address,uint160,uint48)` | 12 | 0 | 12 | 1 |
| Target | `0x3593564c` | `execute(bytes,bytes[],uint256)` | 12 | 0 | 12 | 1 |
| Target | `0x617ba037` | `supply(address,uint256,address,uint16)` | 12 | 0 | 12 | 3 |
| Target | `0x95991276` | `sellGem(address,uint256)` | 11 | 0 | 11 | 1 |
| Target | `0x16c730be` | `deposit(address,uint256,address,address,bytes)` | 11 | 0 | 11 | 4 |
| Target | `0x5d2a9df2` | `send(uint64,bytes32,address,uint256,bytes)` | 11 | 0 | 11 | 3 |
| Target | `0xd0e30db0` | `deposit()` | 10 | 0 | 10 | 4 |
| Target | `0xaefb6f61` | `unresolved` | 10 | 0 | 10 | 1 |
| Target | `0xa14607a1` | `requestWithdrawal(uint256,uint256,address)` | 9 | 0 | 9 | 1 |
| Target | `0xf45346dc` | `deposit(address,uint256,address)` | 9 | 0 | 9 | 3 |
| Target | `0xf3fef3a3` | `withdraw(address,uint256)` | 9 | 0 | 8 | 4 |
| Target | `0xdb006a75` | `redeem(uint256)` | 9 | 0 | 9 | 2 |
| Target | `0x3e64ce99` | `bulkWithdraw(address,uint256,uint256,address)` | 9 | 0 | 9 | 1 |
| Target | `0x50d8cd4b` | `borrow((address,address,address,address,uint256),uint256,uint256,address,address)` | 8 | 0 | 8 | 1 |
| Target | `0x2e1a7d4d` | `withdraw(uint256)` | 8 | 0 | 8 | 2 |
| Target | `0xc9d2ff9d` | `requestUnlock(uint256)` | 8 | 0 | 8 | 1 |
| Target | `0x6bb3b476` | `requestOnChainWithdraw(address,uint128,uint16,uint24)` | 7 | 0 | 7 | 1 |
| Target | `0xba087652` | `redeem(uint256,address,address)` | 7 | 0 | 7 | 4 |
| Target | `0x85b77f45` | `requestDeposit(uint256,address,address)` | 7 | 0 | 7 | 2 |
| Target | `0xe51161ba` | `withdraw(uint256,address,address,uint256[],bool)` | 5 | 0 | 5 | 1 |
| Target | `0xc98444f7` | `deposit(address,address,uint256,bytes32)` | 5 | 0 | 5 | 1 |
| Target | `0xa415bcad` | `borrow(address,uint256,uint256,uint16,address)` | 5 | 0 | 5 | 1 |
| Target | `0xd6681042` | `requestWithdrawals(uint256[],address)` | 4 | 0 | 4 | 1 |
| Target | `0x96f4e9f9` | `ccipSend(uint64,(bytes,bytes,(address,uint256)[],address,bytes))` | 3 | 0 | 3 | 2 |
| Target | `0xb75fa7b3` | `requestWithdraw(address,uint96,uint16,bool)` | 3 | 0 | 3 | 1 |
| Target | `0xb1e8f8ef` | `repay(uint256,uint256,address)` | 3 | 0 | 3 | 1 |
| Target | `0x3df02124` | `exchange(int128,int128,uint256,uint256)` | 2 | 0 | 2 | 1 |
| Target | `0xde0e9a3e` | `unwrap(uint256)` | 2 | 0 | 2 | 1 |
| Target | `0xead5d359` | `withdraw(address,uint256,bool)` | 2 | 0 | 2 | 1 |
| Target | `0x238d6579` | `supplyCollateral((address,address,address,address,uint256),uint256,address,bytes)` | 2 | 0 | 2 | 1 |
| Target | `0x57ecfd28` | `receiveMessage(bytes,bytes)` | 2 | 0 | 2 | 2 |
| Target | `0xd6bda0c0` | `borrow(uint256,uint256,address)` | 2 | 0 | 2 | 1 |
| Target | `0x0ad58d2f` | `withdraw(uint256,uint256,address)` | 2 | 0 | 2 | 1 |
| Target | `0x05921740` | `bridge(uint96,address,bytes,address,uint256)` | 2 | 0 | 2 | 1 |
| Target | `0xfc415e9c` | `requestShares(uint256)` | 1 | 0 | 1 | 1 |
| Target | `0xa64099d2` | `redeemFromRequest(uint256,address,address)` | 1 | 0 | 1 | 1 |
| Target | `0x8a857083` | `deposit(address,uint16,uint8,uint256)` | 1 | 0 | 1 | 1 |
| Target | `0xaa2f892d` | `requestRedeem(uint256)` | 1 | 0 | 1 | 1 |
| Target | `0xc12e43e6` | `claim(address,uint32[])` | 1 | 0 | 1 | 1 |
| Target | `0xb6bf3bc3` | `placeBuySpotOrder(address,address,uint64,uint64)` | 1 | 0 | 1 | 1 |
| Target | `0x7213f469` | `bridgeFromL1(address,address,uint64)` | 1 | 0 | 1 | 1 |
| Target | `0x0b620b81` | `withdraw(address,address,address,uint256)` | 1 | 0 | 1 | 1 |
| Target | `0x0e6d45ce` | `batchConfirmWithdrawals(uint256[])` | 1 | 0 | 1 | 1 |
| Target | `0x2213bc0b` | `exec(address,address,uint256,address,bytes)` | 1 | 0 | 1 | 1 |
| Target | `0x852a12e3` | `redeemUnderlying(uint256)` | 1 | 0 | 1 | 1 |
