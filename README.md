# algoClaim

A Stacks blockchain smart contract for establishing proof-of-existence for proprietary algorithms with immutable IP rights and on-chain derivative licensing management.

## Overview

algoClaim provides a decentralized solution for algorithm creators to establish provable ownership and control over their intellectual property. By minting non-fungible tokens that represent algorithm claims, creators can timestamp their work on the blockchain, grant derivative licenses, and manage IP rights without relying on traditional legal systems.

## Features

- **Immutable Proof-of-Existence**: Mint NFTs that permanently record algorithm ownership with cryptographic hashes
- **Uniqueness Enforcement**: Prevents duplicate claims through algorithm hash verification
- **Derivative Licensing System**: Grant, manage, and revoke licenses for derivative works
- **Time-based License Control**: Support for perpetual or time-limited licenses
- **Sublicensing Permissions**: Flexible license delegation capabilities
- **Parent-Child Relationship Tracking**: Maintain on-chain provenance for derivative algorithms
- **Transferable Claims**: Optional transferability for algorithm ownership tokens
- **License Status Management**: Active/inactive license states with revocation support

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Token Standard**: Non-fungible token (NFT)
- **Contract Name**: algoClaim

### Data Structures

#### NFT Definition
- **algorithm-claim**: Non-fungible token representing algorithm IP rights

#### Maps
- **algorithm-claims**: Stores claim metadata (owner, hash, timestamp, description, transferability)
- **derivative-licenses**: Manages licensing permissions with expiration and sublicensing rights
- **derivative-claims**: Tracks parent-child relationships between original and derivative works
- **hash-to-claim**: Maps algorithm hashes to claim IDs for uniqueness validation

#### Error Codes
- `u100`: Owner-only operation
- `u101`: Not token owner
- `u102`: Claim already exists
- `u103`: Claim not found
- `u104`: Unauthorized operation
- `u105`: Invalid license
- `u106`: License expired

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- Node.js (optional, for testing)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd algoClaim
```

2. Navigate to the contract directory:
```bash
cd algoClaim_contract
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Minting an Algorithm Claim

To establish proof-of-existence for your algorithm:

```clarity
(contract-call? .algoClaim mint-algorithm-claim
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef  ;; algorithm-hash
    u"Machine learning model for predictive analytics"                    ;; description
    true                                                                   ;; is-transferable
)
```

**Parameters:**
- `algorithm-hash`: SHA-256 hash of your algorithm (32 bytes)
- `description`: Human-readable description (max 256 UTF-8 characters)
- `is-transferable`: Whether the claim can be transferred to another principal

### Granting a Derivative License

To allow another party to create derivative works:

```clarity
(contract-call? .algoClaim grant-derivative-license
    u1                                ;; claim-id
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; licensee
    (some u52560)                     ;; expires-at (optional, ~1 year in blocks)
    true                              ;; can-sublicense
)
```

**Parameters:**
- `claim-id`: ID of the parent algorithm claim
- `licensee`: Principal address receiving the license
- `expires-at`: Optional expiration block height (none for perpetual)
- `can-sublicense`: Whether licensee can grant sublicenses

### Minting a Derivative Claim

To create a derivative work based on a licensed algorithm:

```clarity
(contract-call? .algoClaim mint-derivative-claim
    u1                                                                     ;; parent-claim-id
    0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890    ;; algorithm-hash
    u"Enhanced ML model with additional features"                         ;; description
    false                                                                  ;; is-transferable
)
```

### Revoking a License

To revoke a previously granted license:

```clarity
(contract-call? .algoClaim revoke-derivative-license
    u1                                ;; claim-id
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; licensee
)
```

### Transferring a Claim

To transfer ownership of a transferable claim:

```clarity
(contract-call? .algoClaim transfer-claim
    u1                                ;; claim-id
    'ST2PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; recipient
)
```

### Querying Claim Information

Read-only functions for retrieving claim data:

```clarity
;; Get full claim details
(contract-call? .algoClaim get-claim-details u1)

;; Get claim owner
(contract-call? .algoClaim get-claim-owner u1)

;; Get license details
(contract-call? .algoClaim get-license-details u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Check if license is valid
(contract-call? .algoClaim has-valid-license u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get parent claim for derivative
(contract-call? .algoClaim get-parent-claim u2)

;; Get next available claim ID
(contract-call? .algoClaim get-next-claim-id)

;; Look up claim by algorithm hash
(contract-call? .algoClaim get-claim-by-hash 0x1234...)
```

## Contract Functions Documentation

### Public Functions

#### mint-algorithm-claim
```clarity
(mint-algorithm-claim (algorithm-hash (buff 32)) (description (string-utf8 256)) (is-transferable bool))
```
Mints a new algorithm claim NFT to establish proof-of-existence.

**Returns:** `(response uint uint)` - Claim ID on success

**Validations:**
- Algorithm hash must not already exist
- Mints NFT to transaction sender
- Records timestamp at current block height

#### mint-derivative-claim
```clarity
(mint-derivative-claim (parent-claim-id uint) (algorithm-hash (buff 32)) (description (string-utf8 256)) (is-transferable bool))
```
Mints a derivative claim based on a parent algorithm with valid license.

**Returns:** `(response uint uint)` - Claim ID on success

**Validations:**
- Parent claim must exist
- Caller must have active license for parent claim
- License must not be expired
- Algorithm hash must be unique

#### grant-derivative-license
```clarity
(grant-derivative-license (claim-id uint) (licensee principal) (expires-at (optional uint)) (can-sublicense bool))
```
Grants a derivative license to another principal.

**Returns:** `(response bool uint)`

**Validations:**
- Caller must be the claim owner
- Creates active license with specified parameters

#### revoke-derivative-license
```clarity
(revoke-derivative-license (claim-id uint) (licensee principal))
```
Revokes a previously granted derivative license.

**Returns:** `(response bool uint)`

**Validations:**
- Caller must be the claim owner
- License must exist
- Sets license to inactive state

#### transfer-claim
```clarity
(transfer-claim (claim-id uint) (recipient principal))
```
Transfers claim ownership to another principal.

**Returns:** `(response bool uint)`

**Validations:**
- Caller must be the claim owner
- Claim must be marked as transferable
- Updates NFT ownership and claim metadata

### Read-Only Functions

#### get-claim-details
```clarity
(get-claim-details (claim-id uint))
```
Returns complete claim metadata including owner, hash, timestamp, description, and transferability.

#### get-claim-owner
```clarity
(get-claim-owner (claim-id uint))
```
Returns the current owner of the claim NFT.

#### get-license-details
```clarity
(get-license-details (claim-id uint) (licensee principal))
```
Returns license information including grant time, expiration, sublicensing rights, and active status.

#### has-valid-license
```clarity
(has-valid-license (claim-id uint) (licensee principal))
```
Checks if a principal has a currently valid (active and not expired) license.

#### get-parent-claim
```clarity
(get-parent-claim (derived-claim-id uint))
```
Returns the parent claim ID for a derivative work.

#### get-next-claim-id
```clarity
(get-next-claim-id)
```
Returns the next claim ID that will be assigned.

#### get-claim-by-hash
```clarity
(get-claim-by-hash (algorithm-hash (buff 32)))
```
Looks up a claim ID by its algorithm hash.

## Deployment Guide

### Devnet Deployment

1. Start a local Clarinet devnet:
```bash
clarinet integrate
```

2. Deploy the contract:
```bash
clarinet deploy --devnet
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Verify deployment:
```bash
clarinet console --testnet
```

### Mainnet Deployment

1. Review and configure `settings/Mainnet.toml`

2. Ensure thorough testing on testnet

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Document the deployed contract address for integration

### Post-Deployment Verification

After deployment, verify the contract:

```clarity
;; Check contract is accessible
(contract-call? .algoClaim get-next-claim-id)

;; Test minting (devnet/testnet only)
(contract-call? .algoClaim mint-algorithm-claim
    0x...
    u"Test algorithm"
    true)
```

## Security Notes

### Best Practices

1. **Algorithm Hash Generation**: Use SHA-256 or similar cryptographic hash functions to generate algorithm hashes. Never store the actual algorithm code on-chain.

2. **Hash Uniqueness**: The contract enforces hash uniqueness. Ensure your algorithm hash is sufficiently unique to prevent collisions.

3. **License Expiration**: Always specify realistic expiration times. Block heights on Stacks occur approximately every 10 minutes (600 seconds).

4. **Transferability**: Carefully consider whether claims should be transferable. Non-transferable claims provide stronger proof of original authorship.

5. **License Verification**: Always verify license validity before creating derivative works using `has-valid-license`.

### Known Limitations

1. **No Automatic License Renewal**: Expired licenses must be re-granted manually.

2. **License Revocation**: Revoked licenses do not affect existing derivative claims created while the license was active.

3. **Hash-Only Storage**: The contract stores only hashes, not the actual algorithm. Maintain secure off-chain storage of your algorithm code.

4. **Block Height Timing**: License expiration is based on block height, not wall-clock time. Plan accordingly for time-sensitive licenses.

5. **No Multi-Parent Support**: Each derivative claim can only reference a single parent claim.

### Audit Recommendations

Before production use, consider:

- Professional smart contract audit
- Comprehensive test coverage
- Integration testing with real-world scenarios
- Gas cost optimization review
- Edge case validation (especially around license expiration boundaries)

## License Calculation

To calculate expiration block heights:

```
Blocks per hour: ~6 (10 minutes per block)
Blocks per day: ~144
Blocks per week: ~1,008
Blocks per month: ~4,320
Blocks per year: ~52,560

Example for 1-year license:
expires-at = current-block-height + 52,560
```

## Contributing

Contributions are welcome. Please ensure:

- Code follows Clarity best practices
- All functions include comprehensive tests
- Documentation is updated for any changes
- Security implications are reviewed

## Support

For issues, questions, or contributions, please refer to the project repository issue tracker.

## Version

Current version: 1.0.0
