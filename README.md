
## Overview

InputProof provides a decentralized solution for agricultural supply chain transparency by allowing farmers, suppliers, and consumers to track the complete provenance of farming inputs. The system maintains immutable records of seed and fertilizer origins, certifications, and usage throughout the farming lifecycle.

## Features

- **Input Registration**: Register seeds and fertilizers with detailed origin information
- **Verification System**: Multi-level verification process for input authenticity
- **Batch Tracking**: Track inputs by batch numbers for precise traceability
- **Certification Management**: Store and verify organic/sustainable certifications
- **Usage Records**: Track when and where inputs are used in farming operations
- **Quality Assurance**: Rating and feedback system for input quality

## Smart Contract Architecture

### Core Data Structures

- **Input Records**: Comprehensive tracking of seed and fertilizer details
- **Verification Status**: Multi-tier verification system (pending, verified, rejected)
- **Batch Information**: Production date, expiry, and quantity tracking
- **Certification Data**: Organic, sustainable, and quality certifications
- **Usage Logs**: When, where, and how inputs are used

### Key Functions

- `register-input`: Register new farming inputs
- `verify-input`: Verify input authenticity and quality
- `record-usage`: Log input usage in farming operations
- `add-certification`: Add certifications to inputs
- `rate-quality`: Rate input quality after usage

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Installation

1. Clone this repository
2. Navigate to the project directory
3. Run `clarinet check` to validate contracts
4. Deploy to testnet or mainnet

### Testing

```bash
clarinet test
```

### Deployment

```bash
clarinet deploy --testnet
```

## Contract Details

### Input Types Supported

- **Seeds**: Variety, origin farm, harvest date, genetic information
- **Fertilizers**: Composition, manufacturer, production batch, certification status
- **Both**: Quality ratings, verification status, usage history

### Verification Levels

1. **Basic**: Self-reported information
2. **Verified**: Third-party verification completed
3. **Certified**: Official certification body approval

### Usage Tracking

- Farm location where inputs are used
- Application date and method
- Quantity used
- Results and outcomes

## Benefits

- **Transparency**: Complete supply chain visibility
- **Trust**: Immutable blockchain records
- **Compliance**: Easy regulatory compliance tracking
- **Quality**: Feedback-driven quality improvements
- **Sustainability**: Track sustainable farming practices

## Contributing

We welcome contributions to improve the InputProof system. Please follow standard Clarity development practices and ensure all tests pass.

## License

This project is licensed under the MIT License.

## Support

For questions and support, please open an issue in this repository.