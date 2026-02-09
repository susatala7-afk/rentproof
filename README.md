## Overview

RentProof is a decentralized tenant reputation platform built on the Stacks blockchain using Clarity smart contracts. The system creates an immutable, transparent record of rental histories, payment behavior, and property condition reports that landlords and tenants can trust.

## Core Features

### For Tenants
- **Immutable Rental History**: Build a verifiable track record of rental payments and property care
- **Reputation Score**: Earn reputation points based on timely payments and positive reviews
- **Portable Records**: Carry your rental history across properties and jurisdictions
- **Dispute Resolution**: Submit evidence and contest unfair ratings

### For Landlords
- **Tenant Verification**: Access verified rental histories before signing leases
- **Payment Tracking**: Record on-time and late payments with timestamps
- **Property Condition**: Document move-in and move-out conditions
- **Review System**: Leave verified reviews tied to actual lease agreements

### For Property Managers
- **Lease Management**: Track active and historical leases on-chain
- **Automated Scoring**: Reputation automatically calculated from payment history
- **Reporting Tools**: Generate tenant reports from blockchain data

## Smart Contract Architecture

The RentProof contract implements:

- **Tenant Profiles**: Unique profiles with reputation scores and rental history
- **Lease Records**: Immutable lease agreements with terms and parties
- **Payment Logging**: Timestamped payment records with status tracking
- **Review System**: Landlord and tenant reviews with verification
- **Reputation Algorithm**: Score calculation based on payment history and reviews
- **Dispute Mechanism**: Challenge unfair entries with evidence submission

## Technical Details

- **Language**: Clarity (Stacks Blockchain)
- **Development Tool**: Clarinet CLI
- **Contract Size**: 200+ lines of production-ready code
- **Data Storage**: On-chain maps and variables for persistence
- **Access Control**: Role-based permissions for tenants, landlords, and admins

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm (for testing)

### Installation

```bash
cd rentproof
clarinet check
```

### Testing

```bash
clarinet test
```

## Usage

### Register as Tenant
Tenants create profiles to start building their reputation.

### Create Lease Record
Landlords initialize lease agreements on-chain with tenant addresses.

### Log Payments
Record each rental payment with timestamp and amount.

### Submit Reviews
Both parties can review each other after lease completion.

### Check Reputation
Query tenant reputation scores based on payment and review history.

## Data Structures

- **Tenant Profile**: principal, reputation-score, total-leases, on-time-payments
- **Lease Record**: lease-id, landlord, tenant, start-date, end-date, monthly-rent, deposit
- **Payment Record**: payment-id, lease-id, amount, timestamp, status
- **Review**: review-id, lease-id, reviewer, rating, timestamp

## Security Considerations

- Principal-based authentication
- Input validation on all public functions
- Protected admin functions
- Immutable historical records
- No external contract dependencies

## License

MIT License

## Contributing

This is a demonstration project. For production use, conduct thorough security audits.

## Contact

Built with Clarity on Stacks blockchain.
