
## Overview

This smart contract enables students and educators to trade textbook access through non-fungible tokens. Each textbook is represented as a unique NFT that can be purchased outright or rented for specified periods. The system tracks ownership, rental periods, pricing, and availability without requiring centralized intermediaries.

## Core Features

### Textbook Registration
- List textbooks with metadata (title, author, ISBN, edition)
- Set purchase and rental prices
- Define rental duration options
- Track textbook condition and availability

### Purchase Operations
- Buy textbooks with permanent NFT ownership transfer
- Automatic payment routing to sellers
- Transfer ownership between users
- View purchase history

### Rental System
- Rent textbooks for specific time periods
- Automatic expiration tracking
- Rental extension capabilities
- Return mechanism with status updates

### Marketplace Functions
- Browse available textbooks
- Search by metadata fields
- Filter by price range and availability
- View active rental agreements

## Technical Architecture

### Data Structures
- **NFT Registry**: Maps token IDs to textbook metadata
- **Ownership Tracking**: Current owner and rental status
- **Pricing Models**: Purchase price and rental rates
- **Rental Agreements**: Active rentals with expiration timestamps
- **Transaction History**: Complete audit trail

### Access Control
- Owner-only listing modifications
- Rental authorization checks
- Transfer permission validation
- Administrative override capabilities

## Usage

### For Sellers
1. Register textbook with complete metadata
2. Set purchase and rental pricing
3. Transfer ownership upon sale
4. Update availability status

### For Buyers
1. Browse available textbooks
2. Purchase for permanent access
3. Receive NFT ownership token
4. Resell when no longer needed

### For Renters
1. Search available rentals
2. Pay rental fee for time-limited access
3. Extend rental if needed
4. Return upon expiration

## Security Features

- Ownership verification for all operations
- Rental period enforcement
- Payment validation before transfers
- Duplicate listing prevention
- Expired rental cleanup

## Development

Built with Clarity smart contract language on Stacks blockchain. Designed for simplicity, transparency, and fair exchange between students.

## License

Open source for educational use.
