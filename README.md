# SeniorBond

A decentralized synthetic assets protocol on the Stacks blockchain that issues SeniorCare tokens pegged to demographic and eldercare service demand oracles. The protocol generates yield tied to aging population metrics, creating a unique DeFi instrument linked to real-world demographic trends.

## Overview

SeniorBond enables users to mint synthetic SeniorCare (SENIOR) tokens by depositing collateral. The protocol's yield mechanism is dynamically adjusted based on oracle-fed demographic data, including aging population ratios and eldercare demand indices. This creates an innovative financial instrument that reflects the growing global demand for senior care services.

## Features

- **Collateralized Token Minting**: Mint SENIOR tokens by depositing collateral at a configurable ratio (default 150%)
- **Oracle-Driven Yield**: Dynamic yield rates calculated from demographic and eldercare demand metrics
- **Dual Oracle System**: Tracks aging-ratio and demand-index metrics for accurate yield calculations
- **Yield Accumulation**: Users earn yield on minted tokens based on aging population trends
- **Token Management**: Full token lifecycle including minting, burning, and transfers
- **Position Tracking**: Comprehensive tracking of user collateral, minted tokens, and accumulated yield
- **Oracle Staleness Protection**: Built-in checks to ensure oracle data freshness (24-hour threshold)
- **Administrative Controls**: Protocol pause, yield rate adjustments, and collateral ratio management
- **Authorized Oracle Updates**: Permissioned oracle updaters for data integrity

## Technical Specifications

### Blockchain Platform
- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity (Version 3)
- **Token Standard**: SIP-010 Fungible Token

### Token Details
- **Name**: SeniorCare Token
- **Symbol**: SENIOR
- **Decimals**: 6

### Key Parameters
- **Minimum Collateral Ratio**: 150% (15000 basis points)
- **Base Yield Rate**: 5% (500 basis points)
- **Maximum Yield Rate**: 20% (2000 basis points)
- **Oracle Staleness Threshold**: 144 blocks (~24 hours)
- **Basis Points**: 10000 (100%)

### Oracle Metrics
- **aging-ratio**: Demographic aging population ratio
- **demand-index**: Eldercare service demand index

### Yield Calculation
The protocol calculates yield using the formula:
```
total-yield = base-rate + aging-multiplier + demand-multiplier
aging-multiplier = (aging-ratio * 100) / 10000
demand-multiplier = (demand-index * 50) / 10000
```

Yield is capped at the maximum yield rate (20%) and distributed based on:
```
pending-yield = (minted-amount * yield-rate * blocks-elapsed) / (basis-points * blocks-per-year)
```
Where blocks-per-year = 52560 (365 days * 144 blocks/day)

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks Wallet](https://www.hiro.so/wallet)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd SeniorBond
```

2. Navigate to the contract directory:
```bash
cd SeniorBond_contract
```

3. Install dependencies (if applicable):
```bash
npm install
```

4. Test the contract using Clarinet:
```bash
clarinet test
```

5. Check the contract:
```bash
clarinet check
```

## Usage Examples

### Initialize Oracle Data

Before the protocol can function, oracles must be initialized by the contract owner:

```clarity
;; Initialize aging ratio oracle
(contract-call? .SeniorBond initialize-oracle "aging-ratio" u10000 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Initialize demand index oracle
(contract-call? .SeniorBond initialize-oracle "demand-index" u8000 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Update Oracle Data

Authorized updaters can update oracle values:

```clarity
;; Update aging ratio
(contract-call? .SeniorBond update-oracle "aging-ratio" u12000)

;; Update demand index
(contract-call? .SeniorBond update-oracle "demand-index" u9500)
```

### Mint Tokens

Users can mint SENIOR tokens by depositing collateral:

```clarity
;; Deposit 1500 units of collateral and mint tokens
(contract-call? .SeniorBond mint-tokens u1500000000)

;; With 150% collateral ratio, this mints 1000 SENIOR tokens
```

### Check Position and Yield

View user position and pending yield:

```clarity
;; Get user position details
(contract-call? .SeniorBond get-user-position tx-sender)

;; Get pending yield
(contract-call? .SeniorBond get-pending-yield tx-sender)

;; Get current yield rate
(contract-call? .SeniorBond calculate-yield-rate)

;; Get collateral ratio
(contract-call? .SeniorBond get-collateral-ratio tx-sender)
```

### Claim Yield

Users can claim accumulated yield:

```clarity
;; Claim all pending yield
(contract-call? .SeniorBond claim-yield)
```

### Burn Tokens and Withdraw Collateral

Users can burn tokens to retrieve collateral:

```clarity
;; Burn 500 SENIOR tokens and withdraw proportional collateral
(contract-call? .SeniorBond burn-tokens u500000000)
```

### Transfer Tokens

Transfer SENIOR tokens to another address:

```clarity
;; Transfer 100 SENIOR tokens
(contract-call? .SeniorBond transfer u100000000 tx-sender 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

## Contract Functions Documentation

### Read-Only Functions

#### Token Information
- `get-name()`: Returns token name "SeniorCare Token"
- `get-symbol()`: Returns token symbol "SENIOR"
- `get-decimals()`: Returns token decimals (6)
- `get-total-supply()`: Returns total token supply
- `get-balance(account)`: Returns token balance for an account

#### Oracle Functions
- `get-oracle-data(metric-type)`: Returns oracle data for a specific metric
- `is-oracle-stale(metric-type)`: Checks if oracle data exceeds staleness threshold

#### Position Management
- `get-user-position(user)`: Returns complete user position data
- `get-collateral-ratio(user)`: Calculates user's collateral ratio
- `get-pending-yield(user)`: Calculates pending yield for user

#### Yield Calculation
- `calculate-yield-rate()`: Calculates current protocol yield rate based on oracle data

### Public Functions

#### Oracle Management
- `initialize-oracle(metric-type, initial-value, updater)`: Initialize new oracle metric (owner only)
- `update-oracle(metric-type, new-value)`: Update oracle data (authorized updaters only)

#### Token Operations
- `mint-tokens(collateral-amount)`: Deposit collateral and mint SENIOR tokens
- `burn-tokens(token-amount)`: Burn tokens and withdraw proportional collateral
- `claim-yield()`: Claim accumulated yield as SENIOR tokens
- `transfer(amount, sender, recipient)`: Transfer tokens between addresses

#### Administrative Functions
- `set-base-yield-rate(new-rate)`: Set base yield rate (owner only)
- `set-min-collateral-ratio(new-ratio)`: Set minimum collateral ratio (owner only)
- `toggle-pause()`: Pause/unpause protocol (owner only)
- `authorize-oracle-updater(updater)`: Authorize oracle updater (owner only)
- `revoke-oracle-updater(updater)`: Revoke oracle updater authorization (owner only)

## Deployment Guide

### Testnet Deployment

1. Configure your deployment settings in `SeniorBond_contract/settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet integrate
```

3. Initialize the protocol:
   - Initialize oracle metrics (aging-ratio, demand-index)
   - Authorize oracle updaters
   - Set initial yield parameters if needed

4. Test the deployment:
```bash
clarinet console
```

### Mainnet Deployment

1. Update `SeniorBond_contract/settings/Mainnet.toml` with production parameters

2. Ensure thorough testing on testnet

3. Audit the contract code and security measures

4. Deploy to mainnet:
```bash
clarinet integrate --network mainnet
```

5. Post-deployment checklist:
   - Verify contract deployment and address
   - Initialize all required oracles
   - Set up authorized oracle updaters
   - Configure monitoring for oracle staleness
   - Establish procedures for oracle updates
   - Verify all administrative functions

## Security Notes

### Smart Contract Security

1. **Owner Privileges**: The contract owner has significant control over protocol parameters. Ensure the owner address is secured with a hardware wallet or multi-sig.

2. **Oracle Trust**: The protocol depends on oracle data accuracy. Only authorize trusted oracle updaters and implement monitoring for unusual data patterns.

3. **Staleness Checks**: Oracle data has a 24-hour staleness threshold. Ensure oracles are updated regularly to maintain protocol functionality.

4. **Collateral Ratio**: The minimum collateral ratio of 150% protects against undercollateralization. Do not lower this ratio without careful risk assessment.

5. **Yield Rate Caps**: Maximum yield rate is capped at 20% to prevent excessive token inflation.

6. **Protocol Pause**: The owner can pause minting and burning operations in case of emergency. This does not affect transfers or yield claims.

### User Security Considerations

1. **Collateral Risk**: Users must maintain adequate collateral ratios. Monitor your position regularly.

2. **Oracle Dependency**: Yield calculations depend on external oracle data. Understand the risk of oracle failures or manipulation.

3. **Smart Contract Risk**: As with all smart contracts, there is inherent risk. Never invest more than you can afford to lose.

4. **Yield Volatility**: Yield rates fluctuate based on demographic metrics. Past yield rates do not guarantee future returns.

5. **Liquidity**: Ensure sufficient liquidity exists to exit positions when needed.

### Best Practices

1. **Regular Monitoring**: Monitor your positions, yield accumulation, and collateral ratios frequently.

2. **Oracle Updates**: If you are an authorized oracle updater, maintain regular update schedules and data source integrity.

3. **Claim Yield Periodically**: Regularly claim yield to compound returns and maintain accurate position tracking.

4. **Risk Management**: Maintain collateral ratios well above the minimum threshold to avoid potential liquidation concerns in future protocol updates.

5. **Stay Informed**: Keep up with protocol updates, oracle changes, and demographic trend shifts that may affect yield rates.

## Error Codes

- `u100`: Owner-only function
- `u101`: Not authorized
- `u102`: Insufficient balance
- `u103`: Invalid amount
- `u104`: Oracle not found
- `u105`: Stale oracle data
- `u106`: Invalid oracle data
- `u107`: Already exists
- `u108`: Not found
- `u109`: Invalid yield rate

## Project Structure

```
SeniorBond/
├── README.md
└── SeniorBond_contract/
    ├── Clarinet.toml
    ├── contracts/
    │   └── SeniorBond.clar
    ├── settings/
    │   ├── Devnet.toml
    │   ├── Testnet.toml
    │   └── Mainnet.toml
    └── package.json
```

## Contributing

Contributions are welcome! Please ensure:
- All code follows Clarity best practices
- New features include appropriate tests
- Documentation is updated accordingly
- Security implications are carefully considered

## License

This project is provided as-is for educational and development purposes. Please ensure compliance with local regulations regarding synthetic assets and DeFi protocols.

## Contact and Support

For questions, issues, or contributions, please open an issue in the project repository.

---

**Disclaimer**: This protocol involves significant risks including smart contract risk, oracle dependency, and market volatility. Users should conduct their own research and understand the risks before participating. This is experimental technology and should be used with caution.
