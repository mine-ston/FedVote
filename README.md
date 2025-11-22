# FedVote

Blockchain voting protocol for federal elections and congressional races featuring cryptographic ballot commitments, recursive proof validation, and distributed tabulation.

## Overview

FedVote is a secure, transparent blockchain-based voting system built on the Stacks blockchain using Clarity smart contracts. The protocol implements a two-phase voting mechanism with cryptographic commitments and distributed validation to ensure ballot privacy, vote integrity, and tamper-proof tabulation for federal elections.

## Features

### Core Voting Mechanisms

- **Cryptographic Ballot Commitments**: Two-phase voting process where voters first submit a cryptographic hash of their vote (commitment phase), then reveal their actual vote with proof (reveal phase)
- **Recursive Proof Validation**: Chain of cryptographic proofs linking each validation to previous proofs, creating an auditable trail
- **Distributed Tabulation**: Multiple validators independently submit vote tallies, requiring consensus before finalization
- **Time-Locked Voting Periods**: Block-height based election windows ensuring votes are submitted during active periods

### Security Features

- **Voter Registry**: Pre-registration requirement preventing unauthorized voting
- **Double-Vote Prevention**: Cryptographic enforcement preventing voters from casting multiple ballots
- **Commitment-Reveal Scheme**: Separation of vote commitment and reveal phases to prevent vote manipulation
- **Admin Authorization**: Role-based access control for election administration and validation
- **Tamper-Proof Records**: Immutable blockchain storage of all votes and validation proofs

### Election Management

- **Multiple Election Types**: Support for presidential, senate, house, and other federal races
- **Candidate Registry**: Dynamic candidate addition with party affiliation tracking
- **Election Lifecycle**: Automated state management from creation through finalization
- **Vote Counting**: Transparent, verifiable vote tallies per candidate
- **Finalization Lock**: Prevents tabulation changes after election finalization

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks Blockchain
- **Language**: Clarity (Version 3)
- **Epoch**: Latest

### Contract Details
- **Contract Name**: FedVote
- **Version**: 1.0.0
- **Clarity Version**: 3

### Key Data Structures

#### Elections
Stores election metadata including title, type, timing, and status.

#### Candidates
Maintains candidate information with vote counts and validity status.

#### Voter Registry
Tracks registered voters, voting status, and commitment hashes per election.

#### Ballot Commitments
Records cryptographic commitments with block height and reveal status.

#### Ballot Reveals
Stores revealed votes with candidate selection, nonce, and proof hash.

#### Proof Chain
Maintains recursive validation chain linking proofs to previous proofs.

#### Tabulation Validators
Captures independent vote tallies submitted by authorized validators.

### Security Parameters

- **Tabulation Threshold**: Minimum of 3 validators required for consensus
- **Commitment Hash**: 32-byte SHA-256 cryptographic commitment
- **Proof Hash**: 32-byte cryptographic proof identifier
- **Nonce**: 32-byte random value for commitment hiding

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd FedVote
```

2. Navigate to the contract directory:
```bash
cd FedVote_contract
```

3. Install Clarinet (if not already installed):
```bash
# macOS/Linux
curl -L https://github.com/hirosystems/clarinet/releases/download/v1.0.0/clarinet-linux-x64.tar.gz | tar xz

# Or via Homebrew
brew install clarinet
```

4. Verify installation:
```bash
clarinet --version
```

5. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### 1. Creating an Election

```clarity
;; Create a presidential election
;; Start block: 1000, End block: 2000
(contract-call? .FedVote create-election
  "2024 Presidential Election"
  "presidential"
  u1000
  u2000
)
;; Returns: (ok u0) - election ID 0
```

### 2. Adding Candidates

```clarity
;; Add candidates to election ID 0
(contract-call? .FedVote add-candidate
  u0           ;; election-id
  u1           ;; candidate-id
  "Alice Johnson"
  "Democratic"
)

(contract-call? .FedVote add-candidate
  u0
  u2
  "Bob Smith"
  "Republican"
)
```

### 3. Registering Voters

```clarity
;; Register a voter for election ID 0
(contract-call? .FedVote register-voter
  u0
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
)
```

### 4. Submitting Ballot Commitment

```clarity
;; Voter submits cryptographic commitment
;; commitment = SHA256(candidate-id + nonce)
(contract-call? .FedVote submit-ballot-commitment
  u0    ;; election-id
  0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
)
```

### 5. Revealing Ballot

```clarity
;; After election ends, reveal the vote
(contract-call? .FedVote reveal-ballot
  u0    ;; election-id
  u1    ;; candidate-id (Alice Johnson)
  0xabcdef1234567890abcdef1234567890abcdef1234567890abcdef1234567890  ;; nonce
  0x9876543210fedcba9876543210fedcba9876543210fedcba9876543210fedcba  ;; proof-hash
)
```

### 6. Validating Proofs

```clarity
;; Validator submits proof validation
(contract-call? .FedVote validate-proof
  u0    ;; election-id
  0x9876543210fedcba9876543210fedcba9876543210fedcba9876543210fedcba  ;; current-proof
  (some 0x1111111111111111111111111111111111111111111111111111111111111111)  ;; previous-proof
)
```

### 7. Submitting Tabulation

```clarity
;; Validator submits vote tallies
(contract-call? .FedVote submit-tabulation
  u0    ;; election-id
  (list
    { candidate-id: u1, count: u150 }
    { candidate-id: u2, count: u125 }
  )
)
```

### 8. Finalizing Election

```clarity
;; Contract owner finalizes with consensus tallies
(contract-call? .FedVote finalize-tabulation
  u0    ;; election-id
  (list
    { candidate-id: u1, count: u150 }
    { candidate-id: u2, count: u125 }
  )
)
```

### 9. Querying Election Data

```clarity
;; Get election details
(contract-call? .FedVote get-election u0)

;; Get candidate information
(contract-call? .FedVote get-candidate u0 u1)

;; Check voter status
(contract-call? .FedVote get-voter-status u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Get commitment data
(contract-call? .FedVote get-commitment u0 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### create-election
```clarity
(define-public (create-election
  (title (string-ascii 100))
  (election-type (string-ascii 50))
  (start-block uint)
  (end-block uint))
)
```
Creates a new election. Only contract owner can call this function.

**Parameters:**
- `title`: Election name (max 100 characters)
- `election-type`: Type of election (presidential, senate, house, etc.)
- `start-block`: Block height when voting begins
- `end-block`: Block height when voting ends

**Returns:** `(ok election-id)` or error code

**Access:** Contract owner only

---

#### add-candidate
```clarity
(define-public (add-candidate
  (election-id uint)
  (candidate-id uint)
  (name (string-ascii 100))
  (party (string-ascii 50)))
)
```
Adds a candidate to an election before it starts.

**Parameters:**
- `election-id`: Target election identifier
- `candidate-id`: Unique candidate identifier
- `name`: Candidate name
- `party`: Political party affiliation

**Returns:** `(ok true)` or error code

**Access:** Election administrators only

---

#### register-voter
```clarity
(define-public (register-voter
  (election-id uint)
  (voter principal))
)
```
Registers a voter for participation in an election.

**Parameters:**
- `election-id`: Target election identifier
- `voter`: Principal address of the voter

**Returns:** `(ok true)` or error code

**Access:** Election administrators only

---

#### submit-ballot-commitment
```clarity
(define-public (submit-ballot-commitment
  (election-id uint)
  (commitment (buff 32)))
)
```
Submits a cryptographic commitment during the voting period.

**Parameters:**
- `election-id`: Target election identifier
- `commitment`: SHA-256 hash of (candidate-id + nonce)

**Returns:** `(ok true)` or error code

**Access:** Registered voters during active election period

**Validations:**
- Election must be active
- Current block must be within start/end blocks
- Voter must be registered
- Voter must not have already voted

---

#### reveal-ballot
```clarity
(define-public (reveal-ballot
  (election-id uint)
  (candidate-id uint)
  (nonce (buff 32))
  (proof-hash (buff 32)))
)
```
Reveals the actual vote after election ends, with proof validation.

**Parameters:**
- `election-id`: Target election identifier
- `candidate-id`: Selected candidate
- `nonce`: Random value used in commitment
- `proof-hash`: Cryptographic proof identifier

**Returns:** `(ok true)` or error code

**Access:** Voters who submitted commitments

**Validations:**
- Election must have ended
- Commitment must not be already revealed
- Computed hash must match original commitment
- Candidate must be valid

---

#### validate-proof
```clarity
(define-public (validate-proof
  (election-id uint)
  (current-proof (buff 32))
  (previous-proof (optional (buff 32))))
)
```
Creates a validation proof linked to previous proofs in the chain.

**Parameters:**
- `election-id`: Target election identifier
- `current-proof`: Current proof hash
- `previous-proof`: Optional previous proof in chain

**Returns:** `(ok true)` or error code

**Access:** Election administrators

---

#### submit-tabulation
```clarity
(define-public (submit-tabulation
  (election-id uint)
  (tallies (list 20 { candidate-id: uint, count: uint })))
)
```
Submits independent vote tabulation results.

**Parameters:**
- `election-id`: Target election identifier
- `tallies`: List of candidate vote counts

**Returns:** `(ok true)` or error code

**Access:** Election administrators

**Validations:**
- Election must have ended
- Tabulation must not be finalized

---

#### finalize-tabulation
```clarity
(define-public (finalize-tabulation
  (election-id uint)
  (final-tallies (list 20 { candidate-id: uint, count: uint })))
)
```
Finalizes election with consensus vote tallies.

**Parameters:**
- `election-id`: Target election identifier
- `final-tallies`: Final agreed-upon vote counts

**Returns:** `(ok true)` or error code

**Access:** Contract owner only

**Validations:**
- Election must have ended
- Tabulation must not already be finalized

---

#### add-admin
```clarity
(define-public (add-admin
  (election-id uint)
  (admin principal))
)
```
Authorizes an administrator for an election.

**Parameters:**
- `election-id`: Target election identifier
- `admin`: Principal address to authorize

**Returns:** `(ok true)` or error code

**Access:** Contract owner only

---

### Read-Only Functions

#### get-election
```clarity
(define-read-only (get-election (election-id uint)))
```
Returns election details including title, type, blocks, status, and vote count.

---

#### get-candidate
```clarity
(define-read-only (get-candidate (election-id uint) (candidate-id uint)))
```
Returns candidate information including name, party, and vote count.

---

#### get-voter-status
```clarity
(define-read-only (get-voter-status (election-id uint) (voter principal)))
```
Returns voter registration and voting status.

---

#### get-commitment
```clarity
(define-read-only (get-commitment (election-id uint) (voter principal)))
```
Returns ballot commitment data including hash and reveal status.

---

#### get-reveal
```clarity
(define-read-only (get-reveal (election-id uint) (voter principal)))
```
Returns revealed ballot with candidate selection and proof.

---

#### get-proof
```clarity
(define-read-only (get-proof (election-id uint) (proof-hash (buff 32))))
```
Returns proof validation chain entry.

---

#### get-validator-tabulation
```clarity
(define-read-only (get-validator-tabulation (election-id uint) (validator principal)))
```
Returns validator's submitted vote tallies.

---

#### is-authorized-admin
```clarity
(define-read-only (is-authorized-admin (election-id uint) (admin principal)))
```
Checks if an address is an authorized administrator.

---

#### get-election-nonce
```clarity
(define-read-only (get-election-nonce))
```
Returns the current election ID counter.

---

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-authorized | Caller not authorized for this action |
| u102 | err-election-not-found | Election ID does not exist |
| u103 | err-election-not-active | Election is not currently active |
| u104 | err-election-ended | Election has already ended |
| u105 | err-already-voted | Voter has already cast a ballot |
| u106 | err-invalid-candidate | Candidate ID is not valid |
| u107 | err-invalid-commitment | Commitment hash does not match |
| u108 | err-invalid-proof | Proof validation failed |
| u109 | err-tabulation-locked | Tabulation is finalized and locked |
| u110 | err-election-not-ended | Election is still in progress |
| u111 | err-voter-not-registered | Voter is not registered for this election |
| u112 | err-already-registered | Voter is already registered |
| u113 | (unnamed) | End block must be after start block |

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
cd FedVote_contract
clarinet console
```

2. Deploy and test in the REPL:
```clarity
;; Contract is auto-deployed in console
;; Test functions interactively
(contract-call? .FedVote create-election "Test Election" "presidential" u10 u100)
```

### Testnet Deployment

1. Configure network settings in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply --testnet
```

3. Verify deployment:
```bash
clarinet deployments check --testnet
```

### Mainnet Deployment

1. Review and configure `settings/Mainnet.toml`

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

4. Verify contract on Stacks Explorer

### Post-Deployment Steps

1. Record contract principal address
2. Configure election administrators
3. Document deployment parameters
4. Set up monitoring and alerting
5. Prepare voter registration process
6. Establish validator network

## Security Considerations

### Cryptographic Security

- **Commitment Scheme**: Uses SHA-256 for ballot commitments, providing 256-bit security
- **Nonce Requirements**: Random 32-byte nonces must be cryptographically secure
- **Proof Chain**: Recursive validation creates tamper-evident audit trail

### Access Control

- **Role Separation**: Distinct roles for contract owner, election admins, and validators
- **Authorization Checks**: All administrative functions verify caller permissions
- **Owner Privileges**: Only owner can create elections and finalize tabulation

### Voting Integrity

- **Registration Requirement**: Only registered voters can participate
- **Double-Vote Prevention**: Cryptographic enforcement at commitment and reveal stages
- **Time-Lock Protection**: Block height validation ensures votes only during active periods
- **Commitment Verification**: Reveal phase validates against original commitment hash

### Known Limitations

1. **Candidate Limit**: Maximum 20 candidates per election (list constraint)
2. **String Lengths**: Election titles limited to 100 ASCII characters
3. **Tabulation Trust**: Final tabulation depends on contract owner's consensus determination
4. **Off-Chain Coordination**: Validator consensus requires off-chain coordination
5. **Privacy Considerations**: All commitments and reveals are publicly visible on-chain
6. **Nonce Security**: Voters responsible for generating secure random nonces

### Best Practices

- Generate nonces using cryptographically secure random number generators
- Store nonces securely offline until reveal phase
- Verify commitment hash before submitting
- Register validators from independent organizations
- Implement off-chain monitoring of blockchain state
- Conduct security audits before production deployment
- Test extensively on testnet with realistic election scenarios
- Document and verify all administrative actions
- Maintain secure key management for admin principals
- Monitor for unusual voting patterns or anomalies

## Development

### Running Tests

```bash
cd FedVote_contract
clarinet test
```

### Code Validation

```bash
# Check syntax and types
clarinet check

# Run static analysis
clarinet analyze
```

### Project Structure

```
FedVote/
├── README.md
└── FedVote_contract/
    ├── Clarinet.toml          # Project configuration
    ├── contracts/
    │   └── FedVote.clar       # Main contract
    ├── settings/
    │   ├── Devnet.toml        # Local development config
    │   ├── Testnet.toml       # Testnet deployment config
    │   └── Mainnet.toml       # Mainnet deployment config
    ├── package.json
    └── tsconfig.json
```

## License

This project is provided as-is for educational and development purposes. Review all legal and regulatory requirements before deploying for actual elections.

## Contributing

Contributions are welcome. Please ensure:

- All code passes `clarinet check`
- Functions include comprehensive tests
- Documentation is updated for new features
- Security implications are documented
- Changes maintain backward compatibility where possible

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Disclaimer

This smart contract is provided for educational and demonstration purposes. Deploying blockchain-based voting systems for actual federal elections requires compliance with extensive legal, regulatory, and security requirements. Consult legal counsel and security experts before production deployment.
