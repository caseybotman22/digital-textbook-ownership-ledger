# Digital Textbook Ownership Ledger

## Overview

The Digital Textbook Ownership Ledger is a blockchain-based NFT system that enables transparent ownership, transfer, and resale of digital textbooks. Built on the Stacks blockchain using Clarity smart contracts, this platform provides students with true ownership rights over their digital educational materials.

## Problem Statement

Traditional digital textbook platforms lock students into restrictive licensing models where:
- Students cannot resell or transfer their digital textbooks after use
- Access expires after a semester, forcing repurchases
- No secondary market exists for used digital textbooks
- Educational materials become inaccessible once the license ends

## Solution

Our NFT-based ownership system transforms digital textbooks into transferable assets, giving students:
- **True Ownership**: Each textbook is minted as a unique NFT
- **Transfer Rights**: Sell, lend, or gift textbooks to other students
- **Perpetual Access**: Ownership persists beyond academic semesters
- **Secondary Market**: Create a thriving marketplace for used digital textbooks
- **Transparent Ledger**: All ownership records are publicly verifiable on the blockchain

## Architecture

### Smart Contracts

#### 1. Textbook NFT Mint Contract (`textbook-nft-mint.clar`)

This contract handles the creation and management of digital textbook NFTs.

**Key Features:**
- Mint new textbook NFTs with metadata (title, ISBN, edition, publisher)
- Track ownership records on-chain
- Manage textbook inventory and supply
- Query textbook details and ownership information
- Support for multiple editions of the same textbook
- Price management for initial sales

**Core Functions:**
- `mint-textbook`: Create new textbook NFT with complete metadata
- `get-owner`: Retrieve current owner of a textbook NFT
- `get-textbook-info`: Access textbook metadata and details
- `get-last-token-id`: Query total number of minted textbooks

#### 2. Ownership Transfer Contract (`ownership-transfer.clar`)

This contract manages the secondary market for textbook transfers.

**Key Features:**
- Peer-to-peer transfers between students
- Listing system for textbooks available for resale
- Price negotiation and sale execution
- Lending mechanism with time-based returns
- Transfer history and provenance tracking
- Royalty distribution to publishers (optional)

**Core Functions:**
- `transfer-textbook`: Direct transfer between parties
- `list-for-sale`: Place textbook on marketplace
- `purchase-listed-textbook`: Buy from another student
- `lend-textbook`: Temporary transfer with automatic return
- `get-listing`: Query marketplace listings
- `cancel-listing`: Remove textbook from sale

## Technical Stack

- **Blockchain**: Stacks (Bitcoin-anchored Layer 2)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet's built-in testing suite

## Benefits

### For Students
- **Cost Savings**: Recoup investment by reselling textbooks after use
- **Flexibility**: Lend textbooks to classmates or transfer between devices
- **Permanent Access**: Keep reference materials for future use
- **Digital Ownership**: True property rights over digital assets

### For Publishers
- **New Revenue Model**: Earn royalties on secondary sales
- **Piracy Prevention**: Blockchain-verified authentic copies
- **Market Insights**: Transparent usage and transfer data
- **Student Engagement**: Enhanced platform with ownership benefits

### For Educational Institutions
- **Student Satisfaction**: More affordable textbook access
- **Blockchain Innovation**: Leading-edge educational technology
- **Transparency**: Clear audit trail of textbook distribution
- **Interoperability**: Works across multiple platforms and marketplaces

## Use Cases

1. **End-of-Semester Resale**: Student sells textbook to incoming student at reduced price
2. **Study Group Lending**: Temporary transfer between classmates for exam preparation
3. **Archive Building**: Graduates maintain access to reference materials
4. **Gift Transfers**: Alumni donate textbooks to scholarship students
5. **Cross-Institution Sharing**: Transfer textbooks between university libraries

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/caseybotman22/digital-textbook-ownership-ledger.git

# Navigate to project directory
cd digital-textbook-ownership-ledger

# Install dependencies
npm install

# Check contracts
clarinet check
```

### Running Tests

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/textbook-nft-mint_test.ts
```

### Deployment

```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Contract Interactions

### Minting a Textbook

```clarity
(contract-call? .textbook-nft-mint mint-textbook 
  u"Introduction to Computer Science" 
  u"978-0262033848" 
  u"3rd Edition" 
  u"MIT Press"
  u100000000)
```

### Transferring Ownership

```clarity
(contract-call? .ownership-transfer transfer-textbook 
  u1 
  'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC)
```

### Listing for Sale

```clarity
(contract-call? .ownership-transfer list-for-sale 
  u1 
  u50000000)
```

## Security Considerations

- **Ownership Verification**: All transfers verify current ownership before execution
- **Price Protection**: Minimum and maximum price limits prevent exploitation
- **Reentrancy Protection**: Guard clauses prevent recursive calls
- **Access Control**: Only owners can initiate transfers or listings
- **Immutable Records**: Blockchain ensures tamper-proof ownership history

## Future Enhancements

- Integration with university bookstore systems
- Rental agreements with automatic expiration
- Bulk purchase discounts for institutions
- Cross-chain compatibility for broader adoption
- Enhanced metadata including table of contents and sample pages
- Reputation system for buyers and sellers
- Escrow service for secure large transactions

## Contributing

We welcome contributions from the community! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Contact

Project Maintainer: caseybotman22
- GitHub: [@caseybotman22](https://github.com/caseybotman22)

## Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Hiro for Clarinet development tools
- Open-source community for inspiration and support
- Educational institutions pioneering blockchain adoption

---

**Built with ❤️ for students, by students**
