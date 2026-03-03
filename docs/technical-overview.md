# Resolv Protocol -- Technical Overview for Security Researchers

## 1. System Architecture

Resolv is a delta-neutral stablecoin protocol built as a three-layer financial system:

- **USR** -- a USD-pegged stablecoin (utility token, does not bear yield natively). Pegged at $1.
- **RLP** -- Resolv Liquidity Pool token. Variable-price token representing the insurance/excess collateral layer above USR's 100% backing. Absorbs all losses; receives leveraged yield.
- **Vaults** -- Curated yield strategies built on top of USR.

The protocol maintains a delta-neutral portfolio: long ETH/BTC spot positions are fully hedged with short perpetual futures on centralized exchanges (Binance, Hyperliquid, Deribit, Bybit). USD-neutral stablecoins (USDC, USDT) are also held and deployed into DeFi clusters.

The collateral pool has both on-chain and off-chain components. Off-chain is required for futures margin. Majority of ETH/BTC collateral is held on-chain in a smart contract wallet (`0xacb7027f271b03b502d65feba617a0d817d62b8e`). Margin for futures is held at institutional custodians (Fireblocks for Deribit/Bybit, Ceffu for Binance) outside the exchanges via off-exchange delegation.

Proof of reserves: self-reported dashboard at `app.resolv.xyz/collateral-pool` plus third-party verification by Apostro risk curators.

## 2. Token Contracts -- Roles and Mechanics

### USR (Resolv USD)
- Stablecoin. 1:1 mint/redeem against USDC/USDT. Does not bear yield directly.
- Staking USR produces stUSR (rebasing) or wstUSR (non-rebasing, ERC-4626).
- Bridged cross-chain via LayerZero/Stargate.

### RLP (Resolv Liquidity Pool)
- Variable-price token. Price updated every 24 hours.
- Represents excess collateral above USR's 100% backing.
- Absorbs all protocol losses. Receives base reward + risk premium on profits.
- RLP redemption blocked when USR collateralization ratio (CR) < 110%.

### stUSR
- Rebasing token. 1 stUSR = 1 USR always. Quantity increases from staking rewards.
- Stake/unstake is 1:1, instant, no waiting period.

### wstUSR
- Non-rebasing wrapper for stUSR. ERC-4626 vault. Value accrues over time.
- Exchange rate queryable via `convertToAssets(1e18)` on `0x1202F5C7b4B9E47a1A484E8B270be34dbbC75055`.

### RESOLV
- Governance/utility token. Total supply: 1,000,000,000.
- Allocation: Airdrop S1 10%, Ecosystem & Community 40.9%, Team & Contributors 26.7% (1yr cliff, 30mo linear vest), Investors 22.4% (1yr cliff, 24mo linear vest).

### stRESOLV
- Non-transferable in the traditional sense but ERC-20 transferable (transfer recalculates multiplier for recipient).
- Obtained only by staking RESOLV. Unstaking has a 14-day cooldown; re-unstaking during cooldown resets the timer for the entire amount.
- Governs via Snapshot (`resolvgovernance.eth`).

## 3. Mint/Redeem Flow (ExternalRequestsManager)

Both USR and RLP use the same `ExternalRequestsManager` pattern. **Addresses must be whitelisted** to interact.

### Request States
`CREATED` -> `COMPLETED` or `CANCELLED`

### USR Minting
1. User calls `requestMint(address _depositTokenAddress, uint256 _amount, uint256 _minMintAmount)` -- supported tokens: USDC, USDT.
2. Backend processes via `completeMint()`. Emits `MintRequestCompleted`. Uses Pyth oracle for USDC/USDT price. Takes ~1 min (1-5 blocks).
3. Cancellable via `cancelMint(uint256 id)` if not COMPLETED.
4. Minted 1:1 on value basis. Minting fees: currently 0%.

### USR Burning (Redeem)
1. User calls `requestBurn(uint256 _issueTokenAmount, address _withdrawalTokenAddress, uint256 _minWithdrawalAmount)`.
2. Backend processes via `completeBurn()`. Uses Pyth oracle. Takes up to 24 hours.
3. Cancellable via `cancelBurn(uint256 id)` if not COMPLETED.
4. Redemption fees: currently 0%.

### RLP Minting
- Same interface as USR. `RLP minted = (deposit amount * oracle price) / RLP price`. RLP price updated every 24 hours. Minting fees: currently 0%.

### RLP Burning (Redeem)
- Same interface. `Tokens received = RLP burned * RLP price at completion / oracle price of withdrawal token`.
- Takes up to 24 hours. **Blocked if USR CR < 110%**. Redemption fees: currently 0%.

Key security note: the `_minMintAmount` / `_minWithdrawalAmount` parameters serve as slippage protection. If the executable amount is below the minimum, the request stays in CREATED state indefinitely (not auto-cancelled).

## 4. Collateral Pool Composition and Management

### Composition
| Segment | Assets | Hedging |
|---|---|---|
| ETH inventory | ETH + staked ETH (wstETH, weETH) | Short ETH inverse + linear perps |
| BTC inventory | BTC | Short BTC inverse perps |
| USD-neutral | USDC, USDT | None needed (already USD) |

### Futures Positions
| Type | Pair | Collateral | Target Margin | Min Margin |
|---|---|---|---|---|
| Inverse perp | ETHUSD | ETH | 30% | 20% |
| Inverse perp | BTCUSD | BTC | 30% | 20% |
| Linear perp | ETHUSD | USDC | 42.5% | 27.5% |

### Exchanges
- Binance: ETHUSD CM, BTCUSD CM
- Hyperliquid: ETHUSD, BTCUSD
- Deribit: ETHUSD CM, BTCUSD CM
- Bybit: ETHUSD CM

### Custody
| Custodian | Exchange | Wallet |
|---|---|---|
| Fireblocks | Deribit | `0x22062B644aADD7e7Bb11e58C37BC1b022f4Ec3aC` |
| Fireblocks | Bybit | `0x2a144e059cd8a8200298976ce55e8938f33b1d3b` |
| Ceffu | Binance | Omnibus wallet |

### Liquidity Management
- Short-term liquidity (redemptions, margin calls) handled by borrowing ETH against wstETH on **Aave v3 (Ethereum Mainnet)**.
- Target health factor: **2.0**.
- If staked ETH as collateral exceeds 50%, the remaining portion is unstaked to redeem borrowed ETH.

## 5. Treasury Connectors

The protocol deploys collateral into DeFi via treasury extension contracts:

- **LidoTreasuryExtension** -- stakes ETH into Lido (wstETH). Audited Dec 2024 by MixBytes.
- **EtherFiTreasuryExtension** -- deploys into EtherFi (weETH). Audited Jul 2025 by MixBytes. Partnership reward: 120,000 ETHFI distributed to stRESOLV holders over 3 months (Dec 9, 2025 - Mar 3, 2026).
- **Aave v3** -- wstETH collateral / ETH borrowing for liquidity management.
- **TreasuryIntermediateEscrow** -- intermediate escrow for treasury operations. Audited Mar 2025 by MixBytes.
- **Dinero/Pirex** -- implied by DeFi cluster allocations (not explicitly detailed in docs).

## 6. Price Oracles and Aggregators

### USR Oracles
| Oracle | Type | Address/Feed |
|---|---|---|
| Chronicle | Market | USR/USD |
| Pyth | Market | `crypto-usr-usd` |
| Chainlink | Market | `0x34ad75691e25A8E9b681AAA85dbeB7ef6561B42c` |
| RedStone | Market | USR/USD |
| Pyth | Fundamental | `crypto-usr-usd-rr` |
| Resolv | Fundamental | `0x7f45180d6fFd0435D8dD695fd01320E6999c261c` |
| Resolv AggregatorV3 | Fundamental | `0xf9C7c25FE58AAA494EE7ff1f6Cf0b70d7C7ce88c` |

### wstUSR Oracles
| Oracle | Type | Feed |
|---|---|---|
| Pyth Fundamental | Fundamental | `crypto-wstusr-usr-rr` |
| ERC-4626 rate | Fundamental | `convertToAssets(1e18)` on `0x1202F5C7b4B9E47a1A484E8B270be34dbbC75055` |

### RLP Oracles
| Oracle | Type | Address/Feed |
|---|---|---|
| Pyth | Market | `crypto-rlp-usd` |
| Pyth | Fundamental | `crypto-rlp-usd-rr` |
| Resolv | Fundamental | `0xaE2364579D6cB4Bbd6695846C1D595cA9AF3574d` |
| Resolv AggregatorV3 | Fundamental | `0xAdb2c15Fde49D1A4294740aCb650de94184E66b2` |

Fundamental USR and RLP prices are calculated and updated once every 24 hours based on protocol reserves. Mint/redeem operations use Pyth oracles for USDC/USDT pricing.

## 7. Profit Distribution Mechanics

### Epoch
- Duration: 24 hours
- Start/end: 12:00:00 UTC daily

### Profit Sources
- ETH staking rewards
- Futures funding rate income (can be negative)

### Distribution Formula (current, from Feb 19, 2026 onward)
| Reward | Portion | Recipient |
|---|---|---|
| Base Reward | 76.5% (= 85% of 90%) | stUSR + RLP pro rata by TVL |
| Risk Premium | 13.5% (= 15% of 90%) | RLP only |
| Protocol Fee | 10% | Protocol treasury |

### Loss Handling
- 100% of losses allocated to RLP.
- No distributions to stUSR during loss epochs.
- No protocol fees taken during loss epochs.

### Reward Reflection
- **stUSR**: Quantity increases (rebasing). Value stays 1 stUSR = 1 USR.
- **wstUSR**: Value increases (non-rebasing).
- **RLP**: Value increases (or decreases on loss).

### Worked Example
Given $100k TVL ($70k USR, $30k RLP) and $20k epoch profit:
- Base Reward: $20k * 90% * 85% = $15,300 -> stUSR gets $10,710 (70%), RLP gets $4,590 (30%)
- Risk Premium: $20k * 90% * 15% = $2,700 -> all to RLP
- Protocol fee: $20k * 10% = $2,000
- Total to RLP: $7,290. Total to stUSR: $10,710.

### Protocol Fee Ramp History
- Jul 31 - Aug 7, 2025: 2.5%
- Aug 7-14: 5.0%
- Aug 14-21: 7.5%
- Aug 21 onward: 10.0%

## 8. RESOLV Staking (Multiplier Model)

### Core Design
- Liquid, non-term-escrowed vault. Unstaking is permissionless with 14-day cooldown.
- Re-unstaking during cooldown resets the timer for the entire amount.
- Rewards distributed in 14-day epochs. Reward budget >= 5% total token supply (from Season 2).

### Multiplier Model -- Average Holding Period

**Raw Stake (X)**: Number of tokens staked.

**Accumulated Age (A)**: Total token-seconds held. Example: 50 tokens for 1 day = 50 * 86,400 = 4,320,000 token-seconds.

**Weighted Average Holding Period (WAHP)**: `A / X`

**Boost Factor**: `min(1 + WAHP_in_years, 2)` where `WAHP_in_years = WAHP / 31,536,000`

- Minimum multiplier: 1x (new staker)
- Maximum multiplier: 2x (average holding period >= 1 year)

**Effective Balance**: `X * boostFactor`

**Global Effective Supply**: Sum of all users' effective balances. Rewards distributed pro rata to effective balance / global effective supply.

### Checkpoint Behavior
- Multiplier only updates on contract interaction (stake, withdraw, claim rewards).
- Rewards accrued in the past use the effective balance as it was then (no retroactive recalculation).

### Deposit Impact on WAHP
New tokens enter with baseline age of 1 second per token. This dilutes the average:
```
avgAge_new = (old_accumulated_age + new_deposit * 1) / (old_stake + new_deposit)
```

### Withdrawal Impact on WAHP
WAHP is preserved. Accumulated age is scaled proportionally:
```
A_new = A_old * (remaining_stake / old_stake)
```

### stRESOLV Transfers
- Treated as withdrawal from sender + deposit to receiver.
- Recipient's multiplier is reset/reduced due to WAHP recalculation.

### APR Formula
```
APR = (rewardRate * 31,536,000) / totalEffectiveSupply
```
Where `rewardRate = USD_value_of_epoch_rewards / epoch_duration_seconds`.

### Partnership Rewards
- 120,000 ETHFI distributed to stRESOLV holders over 3 months (Dec 9, 2025 - Mar 3, 2026), approved via governance vote.

## 9. ExternalRequestsManager Flow

The `ExternalRequestsManager` contracts govern all USR and RLP supply operations. Key architectural notes:

1. **Whitelist-gated**: All interacting addresses must be whitelisted before calling mint/burn functions.
2. **Async two-step**: User creates request on-chain -> backend (centralized) completes it. This is a trust assumption.
3. **Slippage protection**: `_minMintAmount` / `_minWithdrawalAmount` parameters. Requests that cannot meet minimums stay in CREATED state.
4. **Cancel path**: Users can cancel any request not yet COMPLETED.
5. **State queries**: `mintRequests(uint256 id)` and `burnRequests(uint256 id)` return current state.
6. **Oracle dependency**: Completion uses Pyth oracle prices for token conversion.
7. **Timing**: Mints ~1 minute. Burns up to 24 hours.

## 10. Risk Framework

| Risk | Description | Mitigation |
|---|---|---|
| **Counterparty Credit** | Exchange insolvency losing margin + unrealized gains | Margin held at third-party custodians outside exchanges. RLP covers unrealized gains. Diversified across venues. |
| **Market Risk** | Negative funding rates on short perps | Futures on highly liquid exchanges to reduce spot-futures basis. RLP absorbs all losses. |
| **Liquidity Risk** | Mass RLP withdrawals destabilizing collateral | RLP redemption suspended if USR CR < 110%. |
| **Liquidation Risk** | Futures margin insufficiency on price spikes | Target margin ratios (30% inverse, 42.5% linear) well above minimum (20% / 27.5%). Aave health factor target 2.0. |
| **Oracle Risk** | Stale or manipulated price feeds | Multiple oracle providers (Pyth, Chronicle, Chainlink, RedStone, Resolv). Fundamental prices updated every 24h. |
| **Centralization** | Backend controls completeMint/completeBurn | Whitelist requirement. Cancel mechanism for users. |

## 11. Security Audit History

| Date | Scope | Auditor(s) |
|---|---|---|
| Jan 2026 | ExternalRequestsCoordinator | MixBytes |
| Jul-Aug 2025 | ResolvStakingV2 | Pashov, MixBytes |
| Jul 2025 | EtherFiTreasuryExtension | MixBytes |
| Jul 2025 | RlpUpOnlyPriceStorage, Multicall | MixBytes |
| Apr-May 2025 | ResolvStaking, RewardDistributor with dripper | MixBytes, Pashov (2 reports) |
| Mar 2025 | TreasuryIntermediateEscrow | MixBytes |
| Dec 2024 | LidoTreasuryExtension | MixBytes |
| Dec 2024 | TheCounter, UsrPriceStorage, RlpPriceStorage, ExternalRequestsManager, UsrRedemptionExtension | Pashov, MixBytes |
| Nov 2024 | Treasury, Request Managers, stUSR, wstUSR, USR, RLP, RewardDistributor (core audit) | Sherlock |
| Aug-Sep 2024 | Treasury, Request Manager | MixBytes, Pashov |
| Jul-Aug 2024 | wstUSR | Pessimistic, Pashov |
| May-Jun 2024 | Token Contracts, Request Manager, Staking | MixBytes, Pessimistic |

Bug bounty program: Immunefi

## 12. Smart Contract Addresses

### USR Token
| Chain | Address |
|---|---|
| Ethereum | `0x66a1e37c9b0eaddca17d3662d6c05f4decf3e110` |
| Base | `0x35E5dB674D8e93a03d814FA0ADa70731efe8a4b9` |
| BNB Chain | `0x2492D0006411Af6C8bbb1c8afc1B0197350a79e9` |
| Berachain | `0x2492D0006411Af6C8bbb1c8afc1B0197350a79e9` |
| HyperEVM | `0x0aD339d66BF4AeD5ce31c64Bc37B3244b6394A77` |
| Soneium | `0xb1b385542b6e80f77b94393ba8342c3af699f15c` |
| TAC | `0xb1b385542B6E80F77B94393Ba8342c3Af699f15c` |
| Arbitrum | `0x2492D0006411Af6C8bbb1c8afc1B0197350a79e9` |
| Plasma | `0xb1b385542B6E80F77B94393Ba8342c3Af699f15c` |

### RLP Token
| Chain | Address |
|---|---|
| Ethereum | `0x4956b52aE2fF65D74CA2d61207523288e4528f96` |
| Base | `0xC31389794Ffac23331E0D9F611b7953f90AA5fDC` |
| BNB Chain | `0x35e5db674d8e93a03d814fa0ada70731efe8a4b9` |
| Berachain | `0x35E5dB674D8e93a03d814FA0ADa70731efe8a4b9` |
| HyperEVM | `0x0a3d8466F5dE586FA5F6DE117301e2f90bCC5c48` |
| Soneium | `0x35533f54740f1f1aa4179e57ba37039dfa16868b` |
| TAC | `0x35533f54740F1F1aA4179E57bA37039dfa16868B` |
| Arbitrum | `0x35E5dB674D8e93a03d814FA0ADa70731efe8a4b9` |
| Plasma | `0x35533f54740F1F1aA4179E57bA37039dfa16868B` |

### stUSR / wstUSR
| Contract | Chain | Address |
|---|---|---|
| stUSR | Ethereum | `0x6c8984bc7DBBeDAf4F6b2FD766f16eBB7d10AAb4` |
| wstUSR | Ethereum | `0x1202F5C7b4B9E47a1A484E8B270be34dbbC75055` |
| wstUSR | Base | `0xB67675158B412D53fe6B68946483ba920b135bA1` |
| wstUSR | Soneium | `0x2a52b289ba68bbd02676640aa9f605700c9e5699` |
| wstUSR | HyperEVM | `0x46c1c168Ca597B9e5423Aa7081a0DCE782caEAab` |
| wstUSR | TAC | `0x2a52B289bA68bBd02676640aA9F605700c9e5699` |
| wstUSR | Arbitrum | `0x66CFbD79257dC5217903A36293120282548E2254` |
| wstUSR | Plasma | `0x2a52B289bA68bBd02676640aA9F605700c9e5699` |

### RESOLV / stRESOLV
| Contract | Chain | Address |
|---|---|---|
| RESOLV | Ethereum | `0x259338656198eC7A76c729514D3CB45Dfbf768A1` |
| RESOLV | BNB Chain | `0xdA6CEF7F667d992A60EB823Ab215493aA0c6b360` |
| stRESOLV | Ethereum | `0xfe4bce4b3949c35fb17691d8b03c3cadbe2e5e23` |

### Infrastructure (Ethereum)
| Contract | Address |
|---|---|
| USR Requests Manager | `0xAC85eF29192487E0a109b7f9E40C267a9ea95f2e` |
| RLP Requests Manager | `0x10f4d4EAd6Bcd4de7849898403d88528e3Dfc872` |
| USR Counter | `0xa27a69Ae180e202fDe5D38189a3F24Fe24E55861` |
| RLP Counter | `0xc7AB90c2Ea9271EFB31f5fA2843Eeb4B331eaFA0` |
| Fee Collector | `0x6E02e225329E32c854178d7c865cF70fE1617f02` |
| Treasury/Collateral Wallet | `0xacb7027f271b03b502d65feba617a0d817d62b8e` |
| Deribit Custody (Fireblocks) | `0x22062B644aADD7e7Bb11e58C37BC1b022f4Ec3aC` |
| Bybit Custody (Fireblocks) | `0x2a144e059cd8a8200298976ce55e8938f33b1d3b` |

### Oracles (Ethereum)
| Contract | Address |
|---|---|
| USR Fundamental Oracle | `0x7f45180d6fFd0435D8dD695fd01320E6999c261c` |
| USR AggregatorV3 | `0xf9C7c25FE58AAA494EE7ff1f6Cf0b70d7C7ce88c` |
| USR Chainlink | `0x34ad75691e25A8E9b681AAA85dbeB7ef6561B42c` |
| RLP Fundamental Oracle | `0xaE2364579D6cB4Bbd6695846C1D595cA9AF3574d` |
| RLP AggregatorV3 | `0xAdb2c15Fde49D1A4294740aCb650de94184E66b2` |

### Cross-Chain Bridging
LayerZero infrastructure via Stargate. Secondary markets on Curve and Uniswap (Ethereum), Aerodrome (Base).
