A decentralized civil status verification platform built on the Stacks blockchain using Clarity smart contracts. This system provides tamper-proof, immutable records for birth and marriage certificates issued by authorized government entities.

## Overview

The civil registry system allows authorized government registrars to issue, verify, and manage official birth and marriage certificates on the blockchain. Each certificate is permanently recorded with cryptographic verification, enabling instant validation while maintaining privacy and security.

## Features

### Birth Certificate Management
- Register new births with complete parental and location details
- Amend certificates for corrections or updates
- Verify authenticity of birth records
- Query certificates by ID or citizen address
- Track issuance history and amendments

### Marriage Certificate Management
- Record legal marriages with complete spouse information
- Support for witness verification
- Amendment capability for legal name changes
- Marriage status verification
- Certificate authenticity checking

### Access Control
- Multi-tier authorization system (admin, registrar, verifier)
- Role-based permissions for certificate operations
- Secure registrar management
- Authority delegation and revocation

### Verification System
- Public verification without exposing sensitive data
- Certificate validity checking
- Issuer authentication
- Tamper-proof audit trail

## Contract Architecture

The system consists of a single comprehensive contract that handles:
- User authentication and authorization
- Birth certificate lifecycle management
- Marriage certificate lifecycle management
- Certificate verification and validation
- Administrative functions

## Data Structures

### Birth Certificates
- Certificate ID (unique identifier)
- Child information (name, date of birth, place of birth)
- Parent details (mother and father names)
- Registration metadata (registrar, timestamp)
- Amendment history

### Marriage Certificates
- Certificate ID (unique identifier)
- Spouse information (names, previous surnames)
- Marriage details (date, location)
- Witness information
- Registration metadata
- Amendment tracking

## Usage

### For Government Administrators
- Deploy the contract and become the contract owner
- Authorize trusted registrars to issue certificates
- Manage registrar permissions
- Oversee system integrity

### For Registrars
- Issue birth certificates for newborns
- Record marriage ceremonies
- Process certificate amendments
- Maintain accurate records

### For Citizens
- Verify their own certificates
- Provide certificate references for official purposes
- Request amendments through authorized channels

### For Verifiers
- Check certificate authenticity
- Validate certificate status
- Confirm issuer legitimacy

## Security Features

- Immutable record storage prevents tampering
- Role-based access control protects sensitive operations
- Public key cryptography ensures authenticity
- Transparent audit trail for all operations
- Privacy-preserving verification methods

## Technical Requirements

- Stacks blockchain node access
- Clarinet CLI for development and testing
- Clarity smart contract runtime

## Development

Built with Clarinet and Clarity, following best practices for blockchain-based government services.

## License

Government use license - contact issuing authority for terms.
