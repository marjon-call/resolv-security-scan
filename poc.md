# Proof of Concept Guide - Resolv Protocol

## Overview

Resolv is a stablecoin protocol featuring USR (rebasing stablecoin), stUSR (staked USR), WstUSR (wrapped staked USR), and RLP (Resolv Liquidity Pool) token. The protocol manages a Treasury with connectors to Lido, Aave V3, and Dinero (Pirex ETH), plus cross-chain bridging via LayerZero OFT adapters.

## Architecture

### Core Contracts (Ethereum Mainnet)

| Contract | Address | Description |
|----------|---------|-------------|
| Treasury | 0xc657b23d01907e3af6f8678d47467b3865428691 | Core treasury managing protocol assets |
| ExternalRequestsManager | 0x10f4d4EAd6Bcd4de7849898403d88528e3Dfc872 | Handles external mint/redeem requests |
| ExternalRequestsCoordinator | 0x36C9b5e8F039381d1Da79B94A206af8Bc076c043 | Coordinates external requests |
| UsrExternalRequestsManager | 0xAC85eF29192487E0a109b7f9E40C267a9ea95f2e | USR-specific request management |
| UsrRedemptionExtension | 0x60A7B7915980ed34fDE6e239618fAdCf67897c37 | USR redemption handling |
| SimpleToken (USR) | 0xef4c4bcbe105170810b6ef58a286d9ce97a1fabe | USR stablecoin token |
| StUSR | 0xba1600735a039e2b3bf1d1d2f1a7f80f45973da7 | Staked USR (rebasing) |
| WstUSR | 0x6ed5485d079d7f0cfa8e395499b3c01a6c359cc0 | Wrapped staked USR |
| ResolvToken | 0x5ac0551f79d10f9f2a7ce74eeffad23336060b9a | RESOLV governance token |
| ResolvStakingV2 | 0xd1062547981471b821755c13cafa0f13d099705a | V2 staking contract |
| RewardDistributor | 0x9F805FC8679e5F81a0683c3203ad48417efDAd12 | Distributes rewards to stUSR |
| ChainlinkOracle | 0xD9A411062120a3b8b2B60E8e156d7CD4fD846f81 | Chainlink price oracle |
| Timelock | 0x290D9544669c9c7a64F6899a0a3b28d563F6ebEe | Governance timelock |

### Treasury Connectors
| Contract | Address | Description |
|----------|---------|-------------|
| AaveV3TreasuryConnector | 0xb3ba8216fd3d9404f178aff3359581a9ea52477c | Aave V3 yield strategy |
| LidoTreasuryConnector | 0xa71b614e5ace987b44255702471548df7c71e7ff | Lido stETH strategy |
| DineroTreasuryConnector | 0x9971f773f96f1223c2befa4aa4562ea5ce0af812 | Dinero/Pirex ETH strategy |
| LidoTreasuryExtension | 0x7b10c5098d8a027ffced408a42f47ae1ace5c660 | Lido treasury extension |
| EtherFiTreasuryExtension | 0x0dbD4235fdAB88a8f646dc1678306aD9A0beF998 | EtherFi treasury extension |

### Price Feeds
| Contract | Address | Description |
|----------|---------|-------------|
| USRPriceAggregatorV3Interface | 0x8a93414f88f597922a9829df5f7c94b81bc46f64 | USR price feed |
| RlpPriceAggregatorV3Interface | 0x4e35e7b1e03a37e40b0f1a4ee27813fe2d474ecb | RLP price feed |
| UsrPriceStorage | 0xc16b2a7a773c23e3e9d3325c7b173ef24fc2785d | USR price storage |
| RlpPriceStorage | 0x5e90b0a657643c08a45cbd6a06337b37c98e1aa1 | RLP price storage |
| RlpUpOnlyPriceStorage | 0x40b988e4ee43351c679291b868fa35dc4caa0580 | RLP up-only price storage |

## PoC Environment Setup

This is a multi-profile Foundry project. Each contract compiles under its own profile. To write a PoC test that interacts with deployed contracts, use a mainnet fork.

### Running a PoC

```bash
# Run against mainnet fork (requires MAINNET_RPC_URL env var)
FOUNDRY_PROFILE=contract_Treasury_c657 forge test --fork-url $MAINNET_RPC_URL --match-test test_PoC -vvv
```

### PoC Test Template

See `test/PoC.t.sol` for a ready-to-use template that sets up a mainnet fork with all key contract references.

## Key Areas for Security Review

1. **Treasury fund flows** - deposits, withdrawals, connector interactions
2. **Mint/redeem request lifecycle** - ExternalRequestsManager, UsrExternalRequestsManager, ExternalRequestsCoordinator
3. **Price oracle manipulation** - ChainlinkOracle, price storage contracts, aggregator interfaces
4. **Rebasing token math** - StUSR, ERC20RebasingUpgradeable share/balance calculations
5. **Cross-chain bridging** - SimpleOFTAdapter LayerZero integrations
6. **Access control** - role-based permissions across all contracts
7. **Staking mechanics** - ResolvStakingV2, checkpoints, silo, reward distribution

## Known Issues (Out of Scope)

- Arbitrage opportunity in stUSR contract allowing reward capture without long-term commitment (acknowledged by team, actively being fixed)
