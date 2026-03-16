
## Overview

The Youth Coding Bootcamp Fund creates a trustless environment where sponsors can contribute cryptocurrency to support youth education in technology. Training programs register on-chain, track student progress through verifiable milestones, and receive funding based on successful completion metrics.

## Core Features

### Sponsor Management
- Sponsors contribute funds with optional designation to specific programs
- Track total contributions per sponsor and overall platform statistics
- Withdraw unused funds with configurable time locks
- View detailed contribution history and allocation records

### Training Program Registry
- Programs register with detailed metadata (name, description, duration, cost per student)
- Verification status managed by contract administrators
- Active/inactive status controls program visibility and funding eligibility
- Comprehensive program performance metrics

### Student Enrollment
- Students enroll in verified training programs
- Enrollment requires funding availability and active program status
- Track enrollment dates and current milestone progress
- Automatic fund allocation upon enrollment

### Milestone System
- Programs define progress checkpoints for student advancement
- Instructors validate milestone completion on-chain
- Milestone completion triggers proportional fund releases
- Full program completion unlocks remaining allocated funds

### Fund Distribution
- Automated fund transfers based on verified milestone completion
- Transparent tracking of all fund movements
- Program administrators can claim earned funds
- Emergency withdrawal mechanisms for contract owner

## Technical Specifications

**Contract Language:** Clarity  
**Blockchain:** Stacks  
**Testing Framework:** Clarinet  

## Data Structures

- **Sponsors:** Principal mapping to contribution totals and metadata
- **Programs:** Unique ID-based registry with verification status
- **Students:** Enrollment records linked to programs and progress tracking
- **Milestones:** Program-specific checkpoints with completion validation
- **Fund Pool:** Central treasury with allocation tracking

## Security Features

- Role-based access control (owner, program administrators, instructors)
- Validation checks on all state-changing operations
- Protected fund withdrawal mechanisms
- Integer overflow/underflow protection
- Event logging for transparency and auditability

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Code editor with Clarity syntax support

### Installation

```bash
# Clone or navigate to project directory
cd youth-coding-bootcamp-fund

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run test suite
clarinet test
```

### Deployment

```bash
# Test on devnet
clarinet integrate

# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Usage Examples

### Sponsor Contribution
```clarity
(contract-call? .youth-coding-bootcamp-fund contribute-funds u1000000 (some u1))
```

### Register Training Program
```clarity
(contract-call? .youth-coding-bootcamp-fund register-program 
  "Advanced Web3 Development" 
  "12-week intensive bootcamp" 
  u12 
  u500000)
```

### Enroll Student
```clarity
(contract-call? .youth-coding-bootcamp-fund enroll-student tx-sender u1)
```

### Complete Milestone
```clarity
(contract-call? .youth-coding-bootcamp-fund complete-milestone u1 u101 u1)
```

## Contract Functions

### Public Functions
- `contribute-funds`: Add funds to the pool with optional program designation
- `register-program`: Create new training program entry
- `enroll-student`: Register student in active program
- `complete-milestone`: Mark student milestone as achieved
- `claim-program-funds`: Program administrators withdraw earned funds
- `update-program-status`: Enable/disable program
- `verify-program`: Administrator approval for new programs
- `withdraw-contribution`: Sponsor retrieves unallocated funds

### Read-Only Functions
- `get-program-details`: Retrieve program information
- `get-student-enrollment`: Check student status
- `get-sponsor-info`: View sponsor contribution data
- `get-total-pool-balance`: Check available funds
- `get-program-milestone`: Retrieve milestone details
- `is-program-verified`: Check program verification status

## Configuration

Edit `Clarinet.toml` to customize:
- Contract deployment parameters
- Network settings
- Account configurations

## Testing

```bash
# Syntax validation
clarinet check

# Run full test suite
npm test

# Run specific test file
clarinet test tests/bootcamp-fund_test.ts
```

## Contributing

This project supports youth education in technology. Contributions welcome for:
- Additional milestone validation mechanisms
- Enhanced reporting features
- Multi-signature fund release options
- Integration with external verification services

## License

MIT License - Educational purposes

## Support

For questions or support with this smart contract implementation, refer to the Clarity documentation and Stacks blockchain resources.

## Roadmap

- NFT certificates for program completion
- Reputation scoring for programs and instructors
- Automated matching algorithm for sponsors and students
- Multi-currency support through stablecoin integration
- Governance token for platform decision-making
