# DeFi Saver test fixture

The offline test loads the [Ethereum TokenizedVaultAdapter](https://etherscan.io/address/0x30aB8926FBE6c3aeEf52aFC575E54FAD3ae84a24#code) runtime at its original address. The logger, token and ERC-4626 deposit target are local doubles. See the [upstream deployment list](https://github.com/defisaver/defisaver-v3-contracts/blob/main/addresses/mainnet.json) and [MIT license](LICENSE).

To reproduce the fixture from the repository root and compare it byte for byte, run

```sh
curl -fsSL 'https://sourcify.dev/server/v2/contract/1/0x30aB8926FBE6c3aeEf52aFC575E54FAD3ae84a24?fields=runtimeBytecode.onchainBytecode' |
  python3 -c 'import json,sys; print(json.load(sys.stdin)["runtimeBytecode"]["onchainBytecode"])' |
  cmp - test/defisaver/fixtures/TokenizedVaultAdapter.hex
```
