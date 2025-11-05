
A blockchain-based solution for tracking food donations and distributions with complete transparency and accountability.

## Overview

The Food Bank Registry provides an immutable ledger for food bank operations, enabling donors, food banks, and beneficiaries to verify that donations reach their intended recipients. Every transaction is recorded on-chain, creating a trustless system that eliminates fraud and ensures maximum impact for charitable giving.

## Core Features

### Donation Management
- Register food donations with detailed metadata (type, quantity, expiration date)
- Track donation status from receipt to distribution
- Link donations to specific donor addresses for transparency

### Beneficiary Registration
- Maintain verified beneficiary records with eligibility criteria
- Track distribution history per beneficiary
- Prevent duplicate claims and fraud

### Distribution Tracking
- Record every food distribution event with timestamps
- Associate distributions with specific donations and beneficiaries
- Calculate remaining inventory in real-time

### Food Bank Operations
- Register authorized food bank operators
- Manage multiple food bank locations
- Track operational metrics and impact statistics

## Smart Contract Functions

### Administrative Functions
- `register-food-bank`: Add authorized food bank operators
- `register-beneficiary`: Add verified beneficiaries to the system
- `update-beneficiary-status`: Modify beneficiary eligibility

### Donation Functions
- `record-donation`: Log incoming food donations
- `update-donation-status`: Track donation lifecycle
- `get-donation-details`: Query donation information

### Distribution Functions
- `distribute-food`: Record food distribution to beneficiaries
- `verify-distribution`: Confirm distribution completion
- `get-beneficiary-history`: View beneficiary distribution records

### Query Functions
- `get-total-donations`: Aggregate donation statistics
- `get-active-inventory`: View current available food items
- `get-beneficiary-info`: Retrieve beneficiary details

## Data Structures

### Donations
- Donation ID (unique identifier)
- Donor address
- Food type and category
- Quantity (in units or weight)
- Expiration date
- Timestamp
- Status (pending, available, distributed, expired)

### Beneficiaries
- Beneficiary ID
- Registered address
- Verification status
- Total distributions received
- Last distribution date
- Eligibility status

### Food Banks
- Food bank ID
- Operator address
- Location identifier
- Registration date
- Active status

### Distributions
- Distribution ID
- Donation reference
- Beneficiary reference
- Food bank operator
- Quantity distributed
- Distribution timestamp

## Security Model

- Only registered food banks can record donations and distributions
- Beneficiaries must be pre-verified before receiving distributions
- All records are immutable once created
- Principal-based access control for sensitive operations

## Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd food-bank-registry

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

## Usage Example

```clarity
;; Register a food bank
(contract-call? .food-bank-registry register-food-bank tx-sender u1)

;; Register a beneficiary
(contract-call? .food-bank-registry register-beneficiary 'SP123... u1000)

;; Record a donation
(contract-call? .food-bank-registry record-donation 
  "Canned Vegetables" 
  u100 
  u1735689600)

;; Distribute food to beneficiary
(contract-call? .food-bank-registry distribute-food 
  u1 
  'SP123... 
  u10)
```

## Development

Built with Clarinet and Clarity smart contract language for Stacks blockchain.

### Testing

```bash
clarinet check    # Verify syntax
clarinet test     # Run test suite
clarinet console  # Interactive REPL
```

## Impact Tracking

The system automatically tracks:
- Total pounds/units of food donated
- Number of beneficiaries served
- Distribution efficiency metrics
- Donation utilization rates
- Geographic distribution patterns

## Contributing

This project maintains high standards for code quality and transparency. All contributions must pass syntax validation and maintain the simplicity principle.

## License

MIT License - See LICENSE file for details
