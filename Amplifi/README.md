# Amplifi Smart Contract

A Clarity smart contract for managing liquidity pool multipliers with guardian-based access controls and participant-specific yield calculations.

## Overview

The Amplifi contract implements a flexible multiplier system for managing yield calculations in a liquidity pool. It features role-based access control with a creator and multiple guardians who can adjust multipliers, both globally and per-participant.

## Key Features

- **Dynamic Multiplier Management**: Adjustable yield multipliers represented in basis points (1/100th of a percent)
- **Role-Based Access Control**: Creator and guardian roles with different permission levels
- **Participant-Specific Multipliers**: Individual multipliers can be set for specific participants
- **Historical Snapshots**: Multiplier values are recorded at specific block heights
- **Emergency Controls**: Operational toggle for pausing critical functions
- **Yield Calculations**: Built-in functions for calculating yields based on pool amounts and cycles

## Contract Architecture

### Constants

| Constant | Value | Description |
|----------|-------|-------------|
| `pool-creator` | tx-sender | The address that deployed the contract |
| `max-multiplier` | 10000 | Maximum allowed multiplier (100.00x) |
| `err-creator-only` | 100 | Error: Only creator can perform this action |
| `err-invalid-multiplier` | 101 | Error: Multiplier exceeds maximum or is invalid |
| `err-multiplier-not-found` | 102 | Error: Multiplier snapshot not found |
| `err-forbidden` | 103 | Error: Insufficient permissions |

### Data Variables

| Variable | Initial Value | Description |
|----------|---------------|-------------|
| `core-multiplier` | 500 (5.00x) | The base multiplier for yield calculations |
| `last-sync-block` | 0 | Last block height when multiplier was updated |
| `multiplier-increment` | 100 (1.00x) | Standard increment/decrement amount |
| `is-operational` | true | Contract operational status flag |

### Data Maps

| Map | Key | Value | Purpose |
|-----|-----|-------|---------|
| `verified-guardians` | principal | bool | Tracks authorized guardians |
| `multiplier-snapshots` | uint (block) | {multiplier, block-height, timestamp} | Historical multiplier records |
| `participant-multipliers` | principal | uint | Participant-specific multipliers |

## Multiplier System

Multipliers are represented in **basis points** where:
- 100 basis points = 1.00x multiplier
- 500 basis points = 5.00x multiplier
- 10000 basis points = 100.00x multiplier (maximum)

This allows for precise decimal calculations without floating-point arithmetic.

## Public Functions

### Administrative Functions

#### `bootstrap()`
Initializes the contract by recording the initial multiplier snapshot.
- **Access**: Public
- **Returns**: `(ok true)`

```clarity
(contract-call? .liquidity-pool bootstrap)
```

#### `add-guardian(guardian principal)`
Adds a new guardian with elevated permissions.
- **Access**: Creator only
- **Parameters**: 
  - `guardian`: Principal address to add as guardian
- **Returns**: `(ok true)`

```clarity
(contract-call? .liquidity-pool add-guardian 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### `remove-guardian(guardian principal)`
Removes guardian privileges from an address.
- **Access**: Creator only
- **Parameters**: 
  - `guardian`: Principal address to remove
- **Returns**: `(ok true)`

```clarity
(contract-call? .liquidity-pool remove-guardian 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### `toggle-operational()`
Toggles the contract's operational status. When disabled, multiplier adjustments are blocked.
- **Access**: Creator only
- **Returns**: `(ok bool)` - New operational status

```clarity
(contract-call? .liquidity-pool toggle-operational)
```

### Multiplier Management

#### `set-core-multiplier(new-multiplier uint)`
Sets the global core multiplier and records a snapshot.
- **Access**: Creator or Guardian
- **Parameters**: 
  - `new-multiplier`: New multiplier value (max 10000)
- **Returns**: `(ok true)`
- **Requirements**: Contract must be operational

```clarity
(contract-call? .liquidity-pool set-core-multiplier u750) ;; 7.50x
```

#### `adjust-multiplier(boost bool)`
Incrementally adjusts the core multiplier up or down.
- **Access**: Creator or Guardian
- **Parameters**: 
  - `boost`: true to increase, false to decrease
- **Returns**: `(ok uint)` - New multiplier value
- **Requirements**: Contract must be operational

```clarity
(contract-call? .liquidity-pool adjust-multiplier true) ;; Increase by increment
```

#### `set-increment(increment uint)`
Sets the standard increment/decrement amount for multiplier adjustments.
- **Access**: Creator or Guardian
- **Parameters**: 
  - `increment`: New increment value (max 1000 = 10.00x)
- **Returns**: `(ok true)`

```clarity
(contract-call? .liquidity-pool set-increment u50) ;; 0.50x increment
```

#### `set-participant-multiplier(participant principal, multiplier uint)`
Sets a custom multiplier for a specific participant.
- **Access**: Creator or Guardian
- **Parameters**: 
  - `participant`: Principal address of participant
  - `multiplier`: Custom multiplier value (max 10000)
- **Returns**: `(ok true)`

```clarity
(contract-call? .liquidity-pool set-participant-multiplier 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1000)
```

### Yield Calculations

#### `calculate-yield(pool-amount uint, cycles uint)`
Calculates yield based on the core multiplier.
- **Access**: Public
- **Parameters**: 
  - `pool-amount`: Base amount in pool
  - `cycles`: Number of calculation cycles
- **Returns**: `(ok uint)` - Calculated yield

```clarity
(contract-call? .liquidity-pool calculate-yield u1000000 u12) ;; 1M tokens, 12 cycles
```

**Formula**: `(pool-amount * core-multiplier * cycles) / 10000`

#### `calculate-participant-yield(participant principal, pool-amount uint, cycles uint)`
Calculates yield using participant-specific multiplier if available, otherwise uses core multiplier.
- **Access**: Public
- **Parameters**: 
  - `participant`: Principal address
  - `pool-amount`: Base amount
  - `cycles`: Number of cycles
- **Returns**: `(ok uint)` - Calculated yield

```clarity
(contract-call? .liquidity-pool calculate-participant-yield 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1000000 u12)
```

## Read-Only Functions

### `get-core-multiplier()`
Returns the current global multiplier.
- **Returns**: `uint`

### `get-participant-multiplier(participant principal)`
Returns the multiplier for a specific participant (or core multiplier if not set).
- **Returns**: `uint`

### `get-multiplier-snapshot(target-block uint)`
Retrieves a historical multiplier snapshot at a specific block height.
- **Returns**: `(optional {multiplier: uint, block-height: uint, timestamp: uint})`

### `get-last-sync()`
Returns the block height of the last multiplier update.
- **Returns**: `uint`

### `is-guardian(user principal)`
Checks if an address has guardian privileges.
- **Returns**: `bool`

### `is-pool-operational()`
Returns the contract's operational status.
- **Returns**: `bool`

### `get-increment()`
Returns the current increment value for multiplier adjustments.
- **Returns**: `uint`

### `get-pool-creator()`
Returns the contract creator's address.
- **Returns**: `principal`

### `get-multiplier-percentage()`
Returns the core multiplier as a percentage (basis points / 100).
- **Returns**: `uint`

### `get-effective-multiplier(participant principal)`
Returns the effective multiplier for a participant (custom or core).
- **Returns**: `uint`

## Access Control

### Creator Permissions
The pool creator (contract deployer) has the highest level of access:
- Add and remove guardians
- Toggle operational status
- All guardian permissions

### Guardian Permissions
Guardians can manage multipliers but cannot modify access control:
- Set core multiplier
- Adjust multiplier incrementally
- Set participant-specific multipliers
- Set increment value

### Public Access
All yield calculation functions and read-only functions are publicly accessible.

## Usage Examples

### Initial Setup

```clarity
;; Deploy contract (automatic creator assignment)
;; Bootstrap the contract
(contract-call? .liquidity-pool bootstrap)

;; Add guardians
(contract-call? .liquidity-pool add-guardian 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
(contract-call? .liquidity-pool add-guardian 'ST2CY5V39NHDPWSXMW9QDT3HC3GD6Q6XX4CFRK9AG)
```

### Managing Multipliers

```clarity
;; Set core multiplier to 8.00x
(contract-call? .liquidity-pool set-core-multiplier u800)

;; Gradually increase multiplier
(contract-call? .liquidity-pool adjust-multiplier true)  ;; Now 9.00x
(contract-call? .liquidity-pool adjust-multiplier true)  ;; Now 10.00x

;; Set custom multiplier for VIP participant
(contract-call? .liquidity-pool set-participant-multiplier 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1500) ;; 15.00x
```

### Calculating Yields

```clarity
;; Calculate standard yield for 1M tokens over 12 cycles at 5.00x
(contract-call? .liquidity-pool calculate-yield u1000000 u12)
;; Returns: (ok u600000) = 600,000 tokens

;; Calculate yield for specific participant
(contract-call? .liquidity-pool calculate-participant-yield 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1000000 u12)
;; If participant has 15.00x: Returns (ok u1800000) = 1,800,000 tokens
```

### Emergency Controls

```clarity
;; Pause the contract
(contract-call? .liquidity-pool toggle-operational) ;; Returns (ok false)

;; Attempts to adjust multiplier will now fail
(contract-call? .liquidity-pool adjust-multiplier true) ;; Returns (err u103)

;; Resume operations
(contract-call? .liquidity-pool toggle-operational) ;; Returns (ok true)
```

## Security Considerations

1. **Access Control**: Only the creator can modify guardian list and operational status
2. **Multiplier Bounds**: Maximum multiplier of 100.00x prevents excessive yields
3. **Increment Limits**: Maximum increment of 10.00x prevents drastic changes
4. **Operational Toggle**: Emergency pause mechanism for crisis situations
5. **Historical Records**: Immutable snapshots provide audit trail
6. **Participant Protection**: Individual multipliers can be set without affecting others

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | `err-creator-only` | Action requires creator privileges |
| 101 | `err-invalid-multiplier` | Multiplier exceeds maximum or is invalid |
| 102 | `err-multiplier-not-found` | Requested snapshot does not exist |
| 103 | `err-forbidden` | Insufficient permissions or contract paused |

## Testing Recommendations

1. **Access Control Tests**: Verify creator-only and guardian-only restrictions
2. **Multiplier Bounds**: Test edge cases at 0 and max-multiplier values
3. **Yield Calculations**: Validate mathematical accuracy of yield formulas
4. **Snapshot Integrity**: Confirm snapshots are correctly recorded and retrieved
5. **Emergency Controls**: Test operational toggle in various scenarios
6. **Participant Overrides**: Verify participant-specific multipliers take precedence

## Future Enhancements

Potential improvements for consideration:
- Time-based multiplier decay/growth
- Multi-signature guardian requirements for critical operations
- Automated multiplier adjustments based on pool metrics
- Integration with external price oracles
- Delegation of guardian permissions
- Weighted guardian voting system