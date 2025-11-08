# FortuneBank Smart Contract

A prosperity-based banking system built on the Stacks blockchain where members earn luck points for bounty distributions.

## Overview

FortuneBank is a decentralized banking smart contract that allows users to invest STX tokens and earn "luck points" based on their investment. The bank director periodically declares beneficiaries who receive bounty distributions funded by a percentage of all investments.

## Key Features

- **Investment System**: Deposit STX and earn luck points (1 point per 1 STX)
- **Bounty Fund**: 10% of every investment goes into a communal bounty fund
- **Prosperity Eras**: Periodic distribution cycles where beneficiaries are declared
- **Divestment**: Withdraw your investment and lose corresponding luck points
- **Director Controls**: Administrative functions for managing the bank

## Core Concepts

### Luck Points
- Earned at a 1:1 ratio with STX invested (1 STX = 1 luck point)
- Required to be eligible as a beneficiary
- Lost proportionally when divesting funds

### Bounty Fund
- Accumulates 10% of all member investments
- Distributed to declared beneficiaries each era
- Can be amplified by the bank director

### Prosperity Eras
- Sequential periods for bounty distribution
- Each era has one designated beneficiary
- Beneficiaries must have luck points to be eligible

## Contract Functions

### Public Functions

#### `invest`
```clarity
(invest (sum uint))
```
Invest STX into the bank and earn luck points.
- **Parameters**: `sum` - Amount of STX to invest (minimum 1 STX)
- **Returns**: `(ok true)` on success
- **Effects**:
  - Transfers STX to the contract
  - Awards luck points (1 per STX)
  - Adds 10% to bounty fund
  - Updates bank reserves

**Requirements**:
- Bank must be active
- Investment must meet minimum (1 STX / 1,000,000 microSTX)

#### `divest`
```clarity
(divest (sum uint))
```
Withdraw invested STX from the bank.
- **Parameters**: `sum` - Amount of STX to withdraw (minimum 1 STX)
- **Returns**: `(ok true)` on success
- **Effects**:
  - Returns STX to caller
  - Reduces luck points proportionally
  - Decreases bank reserves

**Requirements**:
- Must have sufficient investment balance
- Amount must meet minimum threshold

#### `withdraw-bounty`
```clarity
(withdraw-bounty (era uint))
```
Claim bounty for a specific era (beneficiary only).
- **Parameters**: `era` - The prosperity era number
- **Returns**: `(ok true)` on success
- **Effects**:
  - Transfers bounty amount to beneficiary
  - Marks bounty as withdrawn
  - Updates total bounties released

**Requirements**:
- Caller must be the declared beneficiary for that era
- Bounty must not have been withdrawn already
- Bounty amount must be greater than 0

### Director-Only Functions

#### `declare-beneficiary`
```clarity
(declare-beneficiary (beneficiary principal))
```
Declare a beneficiary for the current prosperity era.
- **Parameters**: `beneficiary` - Principal address of the lucky member
- **Returns**: `(ok era)` - Returns the era number
- **Effects**:
  - Records beneficiary for current era
  - Records bounty amount
  - Increments prosperity era counter
  - Resets bounty fund to 0

**Requirements**:
- Caller must be the bank director
- Beneficiary must have luck points
- Bounty fund must be greater than 0

#### `toggle-bank-status`
```clarity
(toggle-bank-status)
```
Enable or disable the bank (investments).
- **Returns**: `(ok true)` on success
- **Effects**: Toggles the `bank-active` status

**Requirements**:
- Caller must be the bank director

#### `amplify-bounty`
```clarity
(amplify-bounty (sum uint))
```
Add additional STX to the bounty fund.
- **Parameters**: `sum` - Amount of STX to add
- **Returns**: `(ok true)` on success
- **Effects**: Increases the bounty fund

**Requirements**:
- Caller must be the bank director
- Amount must be greater than 0

### Read-Only Functions

- `get-member-investment (member principal)` - Get total investment for a member
- `get-luck-points (member principal)` - Get luck points balance
- `get-bank-reserves` - Get total bank reserves
- `get-bounty-fund` - Get current bounty fund amount
- `get-prosperity-era` - Get current era number
- `get-era-beneficiary (era uint)` - Get beneficiary for a specific era
- `get-bounty-sum (era uint)` - Get bounty amount for a specific era
- `is-bank-active` - Check if bank is accepting investments
- `has-withdrawn-bounty (member principal) (era uint)` - Check if bounty was withdrawn
- `get-bank-balance` - Get total STX balance of the contract

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u400 | `err-director-access` | Caller is not the bank director |
| u401 | `err-funds-insufficient` | Insufficient funds for operation |
| u402 | `err-minimum-not-met` | Amount below minimum threshold |
| u403 | `err-bank-inactive` | Bank is not accepting investments |
| u404 | `err-no-beneficiary` | No beneficiary declared for era |
| u405 | `err-bounty-withdrawn` | Bounty already withdrawn |
| u406 | `err-member-invalid` | Member has no luck points |
| u407 | `err-beneficiary-mismatch` | Caller is not the beneficiary |

## Usage Examples

### For Members

**1. Invest 5 STX and earn luck points:**
```clarity
(contract-call? .fortunebank invest u5000000)
;; Earns 5 luck points and contributes 0.5 STX to bounty fund
```

**2. Check your luck points:**
```clarity
(contract-call? .fortunebank get-luck-points tx-sender)
```

**3. Divest 2 STX:**
```clarity
(contract-call? .fortunebank divest u2000000)
;; Loses 2 luck points
```

**4. Claim your bounty (if you're a beneficiary):**
```clarity
(contract-call? .fortunebank withdraw-bounty u0)
;; Withdraws bounty from era 0
```

### For Bank Director

**1. Declare a beneficiary:**
```clarity
(contract-call? .fortunebank declare-beneficiary 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

**2. Amplify the bounty fund:**
```clarity
(contract-call? .fortunebank amplify-bounty u10000000)
;; Adds 10 STX to bounty fund
```

**3. Pause/resume the bank:**
```clarity
(contract-call? .fortunebank toggle-bank-status)
```

## Economics

### Investment Flow
1. Member invests X STX
2. Member receives X luck points
3. 90% goes to bank reserves
4. 10% goes to bounty fund

### Distribution Flow
1. Bounty fund accumulates over time
2. Director declares a beneficiary with luck points
3. Beneficiary claims their bounty
4. Era increments, bounty fund resets

## Security Considerations

- **Centralization**: The bank director has significant control over beneficiary selection
- **No Disputes**: Once a beneficiary is declared, there's no mechanism to dispute or change it
- **Single Withdrawal**: Beneficiaries can only withdraw once per era
- **Director Trust**: System relies on director acting fairly in beneficiary selection
- **No Automated Distribution**: Beneficiaries must manually claim their bounties

## Development

### Prerequisites
- Clarity CLI
- Stacks blockchain node or testnet access

### Deployment
1. Deploy the contract to Stacks blockchain
2. The deployer becomes the `bank-director`
3. Bank starts in active state

### Testing
Test the contract using Clarinet or the Stacks CLI:
```bash
clarinet test
```