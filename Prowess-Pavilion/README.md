# LegendChronicle

A decentralized hero achievement registry built on the Stacks blockchain for immortalizing legendary accomplishments.

## Overview

LegendChronicle is a smart contract that allows users to permanently inscribe their achievements on the blockchain. Each legendary deed is recorded with a unique cryptographic proof, title, and timestamp, creating an immutable hall of fame for digital heroes.

## Features

- Inscribe individual legendary deeds with cryptographic proof
- Batch inscribe multiple achievements in a single transaction
- Update deed titles by the original champion
- Track hero statistics and achievement counts
- Admin controls for fee management and hall access
- Treasury management for collected inscription fees

## Constants

- `GUILD_MASTER`: Contract deployer with administrative privileges
- `ERR_FORBIDDEN`: Unauthorized access attempt
- `ERR_ACHIEVEMENT_EXISTS`: Deed already inscribed
- `ERR_ACHIEVEMENT_MISSING`: Deed not found
- `ERR_INVALID_PROOF`: Invalid proof format
- `ERR_FEE_ERROR`: Fee validation error
- `ERR_PAYMENT_ERROR`: Payment processing error
- `ERR_INVALID_TITLE`: Invalid title format
- `ERR_INSUFFICIENT_BALANCE`: Insufficient contract balance

## Data Structures

### hall-of-legends
Stores legendary deed records with the following properties:
- `hero`: Principal of the deed inscriber
- `immortalized-at`: Unix timestamp of inscription
- `chronicle-height`: Block height at inscription
- `deed-title`: ASCII title (max 256 characters)
- `inscription-paid`: Fee paid for inscription

### hero-achievements
Tracks achievement counts per hero:
- `legend-count`: Total number of inscribed deeds

### deed-champion
Maps deed proofs to their original champions

## Public Functions

### inscribe-legend
Inscribe a single legendary deed to the hall of legends.

**Parameters:**
- `deed-proof` (buff 32): 32-byte cryptographic proof
- `deed-title` (string-ascii 256): Achievement title

**Fee:** 1.8 STX (configurable)

**Returns:** Deed details including proof, hero, timestamp, and block height

**Example:**
```clarity
(contract-call? .legend-chronicle inscribe-legend 0x1234...abcd "Defeated the Dragon of Mount Doom")
```

### validate-legend
Verify if a deed is inscribed and retrieve its details.

**Parameters:**
- `deed-proof` (buff 32): 32-byte cryptographic proof

**Returns:** Legend entry or error if not found

### retitle-deed
Update the title of an existing deed. Only the original champion can update.

**Parameters:**
- `deed-proof` (buff 32): 32-byte cryptographic proof
- `updated-title` (string-ascii 256): New title

**Returns:** Boolean success indicator

### inscribe-saga
Batch inscribe up to 10 legendary deeds in a single transaction.

**Parameters:**
- `proof-list` (list 10 (buff 32)): List of deed proofs
- `title-list` (list 10 (string-ascii 256)): List of deed titles

**Fee:** 1.8 STX per deed

**Returns:** List of chronicling results

## Admin Functions

### set-inscription-fee
Adjust the inscription fee. Guild master only.

**Parameters:**
- `new-fee` (uint): New fee in microSTX

### toggle-hall
Open or close the hall for new inscriptions. Guild master only.

**Parameters:**
- `open` (bool): Hall status

### claim-tributes
Withdraw accumulated inscription fees. Guild master only.

**Parameters:**
- `value` (uint): Amount to withdraw in microSTX
- `beneficiary` (principal): Recipient address

**Note:** Beneficiary cannot be the guild master.

## Read-Only Functions

### get-legend-details
Retrieve complete details of an inscribed deed.

**Parameters:**
- `deed-proof` (buff 32): Deed identifier

### get-deed-champion
Get the original champion of a deed.

**Parameters:**
- `deed-proof` (buff 32): Deed identifier

### is-deed-inscribed
Check if a deed proof is already inscribed.

**Parameters:**
- `deed-proof` (buff 32): Deed identifier

**Returns:** Boolean

### get-hero-legends
Get the total number of deeds inscribed by a hero.

**Parameters:**
- `hero` (principal): Hero address

### get-inscription-fee
Get the current inscription fee in microSTX.

### get-legends-total
Get the total number of legends inscribed.

### is-hall-open
Check if the hall is currently accepting new inscriptions.

### get-hall-summary
Get comprehensive hall statistics including master, total legends, current fee, and open status.

### get-contract-balance
Get the current STX balance of the contract.

### is-valid-proof
Validate proof format (32 bytes, non-empty).

**Parameters:**
- `deed-proof` (buff 32): Proof to validate

### is-valid-title
Validate title format (1-256 characters).

**Parameters:**
- `deed-title` (string-ascii 256): Title to validate

### get-hero-stats
Get hero statistics including total deeds and tribute paid.

**Parameters:**
- `hero` (principal): Hero address

## Usage Example

```clarity
;; Inscribe a legendary deed
(contract-call? .legend-chronicle inscribe-legend 
  0xabcd1234567890abcd1234567890abcd1234567890abcd1234567890abcd1234
  "First to conquer the Eternal Labyrinth")

;; Verify the deed
(contract-call? .legend-chronicle validate-legend
  0xabcd1234567890abcd1234567890abcd1234567890abcd1234567890abcd1234)

;; Check hero statistics
(contract-call? .legend-chronicle get-hero-stats 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Update deed title
(contract-call? .legend-chronicle retitle-deed
  0xabcd1234567890abcd1234567890abcd1234567890abcd1234567890abcd1234
  "Legendary Conqueror of the Eternal Labyrinth")
```

## Validation Rules

### Deed Proof
- Must be exactly 32 bytes
- Must not be empty
- Must be unique (not already inscribed)

### Deed Title
- Must be 1-256 ASCII characters
- Cannot be empty
- No special format restrictions

### Fees
- Default: 1.8 STX (1,800,000 microSTX)
- Must be positive
- Automatically collected on inscription

## Security Considerations

- Only the guild master can modify fees and hall status
- Only deed champions can update their deed titles
- Deed proofs are immutable once inscribed
- Contract balance withdrawals require guild master authorization
- Beneficiary of tribute claims cannot be the guild master

## Deployment

Deploy the contract to the Stacks blockchain using Clarinet or Stacks CLI:

```bash
clarinet deployments apply --network testnet
```

## Testing

Use Clarinet for local testing:

```bash
clarinet test
clarinet console
```