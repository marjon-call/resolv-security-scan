# Resolv Protocol - Security Review

Immunefi Instascope export of Resolv protocol smart contracts. Multi-profile Foundry project with 56 contracts, each compiled independently under its own profile.

## Build

```bash
# Build all contracts
bash build.sh

# Build a specific contract
FOUNDRY_PROFILE=contract_Treasury_c657 forge build

# Build for nexus scanner
make -f nexus.makefile
```

## Test (PoC)

```bash
# Run PoC test against mainnet fork
forge test --fork-url $MAINNET_RPC_URL --match-contract PoCTest -vvv
```

## Project Structure

```
src/
  <ContractName>_<addr>/          # Each contract in its own directory
    contracts/                     # Resolv protocol source files
    @openzeppelin/                 # Bundled OpenZeppelin dependencies
    @layerzerolabs/               # Bundled LayerZero dependencies (OFT adapters)
    @aave/                        # Bundled Aave dependencies (connector)
    @chainlink/                   # Bundled Chainlink dependencies (oracle)
test/
  PoC.t.sol                       # PoC test template with mainnet fork
lib/
  forge-std/                      # Foundry test framework
foundry.toml                      # Multi-profile configuration
nexus.scope.md                    # In-scope file paths for security scanner
nexus.makefile                    # Build target for nexus scanner
poc.md                            # PoC guide with contract addresses and architecture
```

## Key Contracts

| Contract | Address | Solc |
|----------|---------|------|
| Treasury | 0xC657B23d01907E3Af6f8678d47467b3865428691 | 0.8.25 |
| ExternalRequestsManager | 0x10f4d4EAd6Bcd4de7849898403d88528e3Dfc872 | 0.8.25 |
| ExternalRequestsCoordinator | 0x36C9b5e8F039381d1Da79B94A206af8Bc076c043 | 0.8.29 |
| UsrExternalRequestsManager | 0xAC85eF29192487E0a109b7f9E40C267a9ea95f2e | 0.8.28 |
| SimpleToken (USR) | 0xEf4c4bcbE105170810B6Ef58A286d9CE97a1fABE | 0.8.25 |
| StUSR | 0xba1600735a039E2b3bF1d1d2f1A7f80F45973DA7 | 0.8.25 |
| WstUSR | 0x6Ed5485D079d7f0cfa8E395499B3C01A6C359CC0 | 0.8.25 |
| ResolvStakingV2 | 0xD1062547981471b821755c13CaFa0F13D099705A | 0.8.28 |
| RewardDistributor | 0x9F805FC8679e5F81a0683c3203ad48417efDAd12 | 0.8.28 |
| ChainlinkOracle | 0xD9A411062120a3b8b2B60E8e156d7CD4fD846f81 | 0.8.28 |

## Immunefi Bounty

https://immunefi.com/bug-bounty/resolv/
