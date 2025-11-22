# Clarity Vehicle Registry

A decentralized vehicle ownership verification system built on the Stacks blockchain using Clarity smart contracts. This system provides transparent vehicle ownership records, theft reporting capabilities, and buyer protection mechanisms.

## Overview

The Clarity Vehicle Registry enables secure and transparent vehicle ownership management through blockchain technology. Vehicle owners can register their vehicles as NFTs, transfer ownership, report theft, manage liens, and flag disputes - all recorded immutably on-chain.

## Features

### Core Functionality

- **Vehicle Registration as NFTs**: Each vehicle is represented as a unique non-fungible token with immutable VIN tracking
- **Ownership Transfer**: Secure peer-to-peer vehicle ownership transfers with validation checks
- **Theft Reporting**: Mark vehicles as stolen with law enforcement integration capability
- **Lien Management**: Financial institutions can place and release liens on vehicles
- **Buyer Protection**: Dispute flagging system for buyer protection against fraud
- **Ownership History**: Complete on-chain audit trail of all ownership changes

### Security Features

- **VIN Validation**: Ensures Vehicle Identification Numbers are unique and properly formatted
- **Authorization Controls**: Only authorized parties can perform specific actions
- **Transfer Restrictions**: Prevents transfers of stolen vehicles or those with active liens
- **Immutable Records**: All data stored permanently on the blockchain

## Smart Contracts

### vehicle-nft-manager.clar

The primary contract handling all vehicle registry operations:

- Vehicle registration and NFT minting
- Ownership transfers with safety checks
- Theft status management
- Lien locking and unlocking
- Buyer dispute flagging
- Comprehensive vehicle data retrieval

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **NFT Standard**: SIP-009 compatible structure
- **Data Storage**: On-chain maps and variables

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm for testing
- Basic understanding of Clarity and blockchain concepts

### Installation

```bash
# Clone the repository
git clone https://github.com/Thompsonparkerjack/clarity-vehicle-registry.git
cd clarity-vehicle-registry

# Install dependencies
npm install

# Run tests
npm test
```

### Running Checks

```bash
# Validate contract syntax
clarinet check

# Run the test suite
clarinet test
```

## Usage Examples

### Registering a Vehicle

```clarity
(contract-call? .vehicle-nft-manager register-vehicle "1HGBH41JXMN109186" "Toyota" "Camry" u2020)
```

### Transferring Ownership

```clarity
(contract-call? .vehicle-nft-manager transfer-vehicle u1 'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC)
```

### Reporting Theft

```clarity
(contract-call? .vehicle-nft-manager report-theft u1)
```

### Checking Vehicle Status

```clarity
(contract-call? .vehicle-nft-manager get-vehicle-info u1)
```

## Data Structure

Each vehicle NFT contains:
- **vehicle-id**: Unique identifier (auto-incrementing)
- **vin**: Vehicle Identification Number (17 characters)
- **owner**: Current owner's principal address
- **make**: Vehicle manufacturer
- **model**: Vehicle model name
- **year**: Manufacturing year
- **is-stolen**: Theft status flag
- **has-lien**: Active lien indicator
- **buyer-dispute**: Dispute flag for fraud protection

## Error Codes

- `u100`: Unauthorized action
- `u101`: Vehicle not found
- `u102`: Invalid VIN format
- `u103`: VIN already registered
- `u104`: Transfer not allowed (stolen or lien)
- `u105`: Vehicle already marked as stolen
- `u106`: Invalid recipient address
- `u107`: Vehicle has active lien

## Development

### Project Structure

```
clarity-vehicle-registry/
├── contracts/
│   └── vehicle-nft-manager.clar
├── tests/
│   └── vehicle-nft-manager.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Testing

The project includes comprehensive test coverage for all contract functions. Tests verify:
- Successful vehicle registration
- Ownership transfer validations
- Theft reporting mechanisms
- Lien management
- Dispute handling
- Error conditions and edge cases

## Security Considerations

- All ownership changes are validated against the current owner
- Stolen vehicles cannot be transferred
- Vehicles with active liens require lien release before transfer
- VIN uniqueness is enforced at registration
- All critical operations emit events for transparency

## Roadmap

- [ ] Integration with government DMV databases
- [ ] Multi-signature support for institutional owners
- [ ] Vehicle history reports
- [ ] Automated lien release upon loan payoff
- [ ] Insurance integration
- [ ] Maintenance record tracking

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License - see LICENSE file for details

## Contact

For questions or support, please open an issue on GitHub.

## Disclaimer

This smart contract system is for demonstration purposes. Always conduct thorough audits before deploying to mainnet with real-world assets.
