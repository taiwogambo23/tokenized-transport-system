A blockchain-based peer-to-peer transportation platform where drivers and riders exchange tokens based on verified trips. Built with Clarity smart contracts on the Stacks blockchain.

## Overview

This system enables a decentralized ride-sharing economy where:
- Riders can request trips and pay with platform tokens
- Drivers earn tokens by completing verified rides
- Trip verification ensures trust between parties
- Token economics incentivize quality service
- All transactions are transparent and recorded on-chain

## Core Features

### Trip Management
- Request new rides with destination and fare details
- Accept trips as registered drivers
- Complete trips with verification
- Cancel trips with proper state management
- View trip history and status

### Driver Operations
- Register as a verified driver
- View and accept available trip requests
- Track earnings and completed trips
- Maintain reputation score based on performance
- Withdraw earned tokens

### Rider Operations
- Create trip requests with token deposits
- Rate completed trips
- Track spending and trip history
- Request refunds for cancelled trips
- View driver ratings before acceptance

### Token Economics
- Platform tokens used for all payments
- Automatic token distribution on trip completion
- Escrow mechanism protects both parties
- Platform fee collection for sustainability
- Driver bonuses for high ratings

## Smart Contract Architecture

### Data Structures

**Drivers**
- Principal address
- Registration status
- Total trips completed
- Average rating
- Total earnings
- Active status

**Trips**
- Unique trip ID
- Rider principal
- Driver principal (when accepted)
- Pickup location
- Destination
- Fare amount
- Trip status (requested, accepted, completed, cancelled)
- Timestamps
- Rating

**Token Balances**
- User token holdings
- Escrow balances for active trips
- Platform fee accumulation

### Security Features

- Only registered drivers can accept trips
- Riders must have sufficient token balance
- Tokens locked in escrow during active trips
- Status transitions strictly validated
- Only trip participants can modify trip state
- Overflow protection on all arithmetic

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project
cd tokenized-transport-system

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

### Running Tests

```bash
# Run all tests
npm test

# Check contract validity
clarinet check
```

### Deployment

```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Usage Examples

### Register as Driver
```clarity
(contract-call? .tokenized-transport register-driver)
```

### Request a Trip
```clarity
(contract-call? .tokenized-transport request-trip 
  "123 Main St" 
  "456 Oak Ave" 
  u50000)
```

### Accept Trip (Driver)
```clarity
(contract-call? .tokenized-transport accept-trip u1)
```

### Complete Trip
```clarity
(contract-call? .tokenized-transport complete-trip u1 u5)
```

## Token Distribution

- **Trip Payment**: 90% to driver
- **Platform Fee**: 10% to platform
- **Bonus Pool**: High-rated drivers receive additional rewards
- **Initial Supply**: Distributed to early users

## Roadmap

- [x] Core trip management system
- [x] Driver and rider registration
- [x] Token escrow mechanism
- [x] Rating system
- [ ] Multi-token support
- [ ] Scheduled rides
- [ ] Driver verification tiers
- [ ] Dispute resolution mechanism

## Security Considerations

- All token transfers use checked arithmetic
- State transitions are strictly controlled
- Access control on all sensitive functions
- No reentrancy vulnerabilities
- Comprehensive input validation

## Contributing

Contributions are welcome! Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure `clarinet check` passes
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For questions or issues:
- Open an issue on GitHub
- Contact the development team
- Join our community Discord

## Acknowledgments

Built on Stacks blockchain using Clarity smart contract language.
