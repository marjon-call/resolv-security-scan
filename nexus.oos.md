# Out of Scope

## Known Issues / Accepted Risks

- **stUSR arbitrage via flash-stake:** Users can borrow funds, stake USR just before reward distribution, then quickly withdraw to capture rewards without long-term commitment. Team acknowledges this and is actively working on fixes.
- **Rounding-based zero-allowance transfers:** Vulnerabilities where `transferSharesFrom` or similar functions allow share transfers without approval due to floor division rounding the underlying amount to zero. Ineligible because exploitation remains economically irrational (gas cost exceeds stolen value).

## In-Scope Impacts (Smart Contracts Only)

Only the following attack impacts are eligible:

**Critical ($100k-$500k):**
- Direct theft of user funds
- Permanent freezing of funds
- Protocol-breaking vulnerabilities (loss of all funds / complete DoS)

**High ($50k-$100k):**
- Theft or permanent freezing of unclaimed yield/royalties
- Temporary freezing of funds (reward doubles per 24h frozen, up to cap)

**Medium ($1k-$10k):**
- Per Immunefi Primacy of Impact framework

## Out of Scope: Everything Else

Any impact or vulnerability type not listed above is out of scope, including but not limited to:

- Governance / centralization / admin key risks (trusted roles)
- Third-party / external protocol issues (Aave, Lido, Dinero/Pirex, EtherFi, LayerZero, Chainlink)
- Pricing oracle manipulation via third-party oracle contracts
- Denial of service without fund impact
- Gas optimization issues
- Informational / best practice findings
- Issues in TransparentUpgradeableProxy contracts (standard OpenZeppelin)
- Front-running / sandwich attacks that don't result in direct fund theft
- Issues requiring access to privileged roles (admin, operator, etc.)
- Vulnerabilities only exploitable on testnets or requiring mainnet state manipulation beyond forking

## Program Rules

- PoC required for all severities
- Testing on local forks only (no mainnet/testnet interaction)
- Upgradeable/pausable contracts: only initial attack counts for reward calculation
- Non-upgradeable contracts: cumulative impact considered, capped at max critical reward
