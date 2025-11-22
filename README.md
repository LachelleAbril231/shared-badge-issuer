# Shared Badge Issuer

## Overview

Shared Badge Issuer is a smart contract suite for badge issuance with a focus on user privacy, verifiability, and low-friction UX. This decentralized platform enables organizations to issue verifiable digital badges while maintaining user privacy and control.

## Features

- **Privacy-Focused**: User data protection with selective disclosure mechanisms
- **Verifiable Credentials**: Cryptographically verifiable badge authenticity
- **Low-Friction UX**: Simple and intuitive badge claiming and verification
- **Decentralized Issuance**: No central authority required for badge validation
- **On-Chain Registry**: Permanent and transparent badge records

## Smart Contracts

### Badge Issuer Registry

The `badge-issuer-registry` contract maintains on-chain records for badge issuers and proofs. It provides:

- Badge issuer registration and management
- Badge template creation and configuration
- Badge issuance to recipients
- Proof verification and validation
- Revocation mechanisms for invalid badges
- Query functions for badge verification

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- Node.js and npm

### Installation

```bash
npm install
```

### Development

Check contract syntax:
```bash
clarinet check
```

Run tests:
```bash
clarinet test
```

## Project Structure

```
shared-badge-issuer/
├── contracts/          # Clarity smart contracts
├── tests/             # Contract tests
├── settings/          # Network configurations
└── Clarinet.toml      # Project configuration
```

## Usage

The badge issuer registry supports:

1. Register as authorized badge issuer
2. Create badge templates with metadata
3. Issue badges to recipient addresses
4. Verify badge authenticity and validity
5. Revoke compromised or invalid badges
6. Query badge ownership and history

## Security

This project implements strong security practices:

- Issuer authorization controls
- Badge uniqueness guarantees
- Revocation safeguards
- Proof verification requirements
- Audit trail for all operations

## Privacy

Privacy features include:

- Minimal data storage
- Selective disclosure support
- Off-chain metadata options
- User-controlled sharing

## License

MIT

## Contributing

Contributions are welcome! Please submit pull requests or open issues for suggestions.

## Support

For questions or support, please open an issue in the repository.
