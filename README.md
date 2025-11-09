# Genetic Testing Consent Management

A blockchain-based medical ethics platform for managing informed consent for genetic testing, result disclosure preferences, and data sharing permissions.

## Overview

This smart contract system provides secure and transparent management of patient consent for genetic testing procedures. It enables healthcare providers, genetic counselors, and patients to document informed consent, track disclosure preferences, control data sharing permissions, and ensure privacy protection throughout the genetic testing process.

## Features

### Informed Consent Management
- Document comprehensive informed consent for genetic testing
- Track understanding of test purposes and implications
- Record consent for specific test types
- Maintain version history of consent forms

### Result Disclosure Preferences
- Patient choice for receiving test results
- Preferences for disclosure of incidental findings
- Family member notification options
- Temporal preferences for result delivery

### Data Sharing Control
- Granular control over genetic data sharing
- Research participation consent
- Third-party access permissions
- Revocation capabilities

### Privacy Protection
- HIPAA-compliant consent tracking
- GINA (Genetic Information Nondiscrimination Act) compliance
- Pseudonymization of patient identifiers
- Audit trail for all consent modifications

### Counseling Coordination
- Link consent to genetic counseling sessions
- Track pre-test and post-test counseling
- Document counselor recommendations
- Ensure informed decision-making

## Contract Structure

### genetic-consent-manager
The main contract managing all genetic testing consent operations including:
- Consent registration and tracking
- Disclosure preference management
- Data sharing permission control
- Privacy protection
- Counseling coordination

## Data Types

- **Consent Record**: Patient ID, test type, consent date, expiration
- **Disclosure Preferences**: Results, incidental findings, family notification
- **Sharing Permissions**: Research, third-party, data use restrictions
- **Counseling Record**: Counselor ID, session date, topics covered
- **Revocation**: Revocation date, reason, scope

## Technical Details

- **Platform**: Stacks Blockchain
- **Language**: Clarity
- **Token Standard**: None (administrative system)
- **Access Control**: Role-based permissions for providers and counselors

## Security & Privacy

- Patient consent is pseudonymized
- No PHI or genetic data stored on-chain
- Immutable audit trail
- HIPAA and GINA compliant patterns
- Granular access controls

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Basic understanding of Clarity smart contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/harperark17/Genetic-testing-consent-management.git

# Navigate to project directory
cd Genetic-testing-consent-management

# Install dependencies
npm install

# Check contract syntax
clarinet check
```

### Testing

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/genetic-consent-manager_test.ts
```

## Usage

### Register Consent
```clarity
(contract-call? .genetic-consent-manager register-consent 
  patient-id 
  test-type 
  consent-date 
  expiration-date)
```

### Set Disclosure Preferences
```clarity
(contract-call? .genetic-consent-manager set-disclosure-preferences 
  consent-id 
  receive-results 
  incidental-findings 
  family-notification)
```

### Grant Data Sharing Permission
```clarity
(contract-call? .genetic-consent-manager grant-sharing-permission 
  consent-id 
  permission-type 
  recipient-id)
```

### Record Counseling Session
```clarity
(contract-call? .genetic-consent-manager record-counseling 
  consent-id 
  counselor-id 
  session-type 
  date)
```

## Contributing

Contributions are welcome! Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Support

For questions or support, please open an issue in the GitHub repository.

## Acknowledgments

Built with Clarity and Clarinet for the Stacks blockchain ecosystem.
