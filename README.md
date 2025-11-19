
## Overview

OpenEdu DAO is a decentralized autonomous organization designed to fund and manage global course creation. This smart contract enables community-driven education funding, course proposal management, voting mechanisms, and transparent fund distribution to course creators worldwide.

## Core Features

- **Course Proposal System**: Educators can submit course proposals with funding requirements
- **DAO Membership**: Stake-based membership with voting rights
- **Voting Mechanism**: Token-weighted voting on course proposals
- **Fund Management**: Transparent treasury management for course funding
- **Milestone-based Disbursement**: Release funds based on course completion milestones
- **Course Registry**: Track all funded courses and their progress
- **Reputation System**: Track contributor reputation for quality assurance

## Smart Contract Functions

### Membership Management
- Join DAO by staking tokens
- Leave DAO and reclaim stake
- Query member information

### Course Proposals
- Submit course proposals with details and funding requests
- Update proposal status
- Track proposal lifecycle

### Voting
- Cast votes on active proposals
- Query vote counts and results
- Execute proposals that pass

### Fund Management
- Contribute to DAO treasury
- Disburse funds to approved courses
- Track milestone completions

### Course Registry
- Register completed courses
- Track course progress
- Query course information

## Technical Details

- **Language**: Clarity (Stacks Blockchain)
- **Development Tool**: Clarinet
- **Contract Type**: Single contract, no cross-contract calls

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
cd openedu-dao
clarinet check
```

### Testing

```bash
clarinet test
```

## Project Structure

```
openedu-dao/
├── contracts/
│   └── openedu-dao.clar
├── tests/
├── settings/
├── docs/
├── Clarinet.toml
├── package.json
└── README.md
```

## Usage Examples

### Join the DAO
Members stake 1000 tokens to join and gain voting rights.

### Submit Course Proposal
Educators submit proposals with course details, requested funding, and milestone structure.

### Vote on Proposals
DAO members vote using their voting power (proportional to stake).

### Fund Distribution
Once approved, funds are released based on milestone completion.

## Governance

- Minimum stake: 1000 tokens
- Proposal threshold: 10% of total DAO stake
- Voting period: 1440 blocks (~10 days)
- Quorum: 30% of voting power must participate

## Security Considerations

- Member stakes locked during active votes
- Milestone-based fund release prevents abuse
- Transparent on-chain voting records
- No external contract dependencies

## Contributing

This is an open source project. Contributions are welcome!

## License

MIT License
