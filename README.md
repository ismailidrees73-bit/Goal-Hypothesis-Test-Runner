# Goal-Hypothesis-Test-Runner

A decentralized A/B testing framework for personal goals and tactics built on the Stacks blockchain using Clarity smart contracts.

## Overview

The Goal-Hypothesis-Test-Runner is a blockchain-based system that enables users to run controlled experiments on their personal goals and strategies. It provides a transparent, immutable record of experiments, hypotheses, and outcomes, allowing users to make data-driven decisions about their personal development and goal achievement strategies.

## Core Features

### Experiment Management
- Create and track A/B tests for personal goals
- Define clear success metrics and variants
- Set experiment parameters (duration, sample size, etc.)
- Track experiment lifecycle from setup to conclusion

### Sequential Analysis
- Apply Sequential Probability Ratio Test (SPRT) for early stopping
- Implement Bayesian updates for continuous learning
- Monitor statistical significance in real-time
- Optimize experiment duration based on confidence levels

### Counterfactual Recording
- Log hypothetical outcomes under alternate plans
- Compare actual results against counterfactual scenarios
- Build historical decision-making patterns
- Enable retrospective analysis and learning

## Smart Contracts

This project consists of three interconnected smart contracts:

### 1. experiment-designer
Generates controllable variants with clear success metrics. Handles the creation, configuration, and initialization of new experiments.

**Key Functions:**
- Create new experiments with defined parameters
- Set up control and treatment groups
- Define success metrics and measurement criteria
- Configure experiment variants

### 2. sequential-analyzer
Applies statistical methods for early stopping and continuous analysis. Implements SPRT and Bayesian updates to determine experiment significance.

**Key Functions:**
- Perform sequential analysis on experiment data
- Calculate statistical significance
- Determine early stopping conditions
- Update posterior probabilities

### 3. counterfactual-recorder
Logs alternative outcomes and tracks what would have happened under different strategies.

**Key Functions:**
- Record counterfactual scenarios
- Store alternate pathway data
- Query historical counterfactuals
- Compare actual vs hypothetical outcomes

## Technical Architecture

### Data Types
- **Experiments**: Structured data containing experiment metadata, status, and results
- **Variants**: Different approaches being tested (control vs treatment)
- **Metrics**: Success criteria and measurement parameters
- **Analysis Results**: Statistical outputs and significance levels

### Access Control
- Experiment creators have ownership rights
- Read access is public for transparency
- Write access restricted to authorized parties
- Admin functions for system maintenance

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Goal-Hypothesis-Test-Runner

# Install dependencies
npm install

# Check contracts
clarinet check
```

### Running Tests

```bash
# Run all tests
npm test

# Check contract syntax
clarinet check

# Run specific test file
npm test -- experiment-designer.test.ts
```

## Usage Example

### Creating an Experiment

```clarity
;; Create a new goal experiment
(contract-call? .experiment-designer create-experiment
  u1 ;; experiment-id
  "Morning Routine A/B Test" ;; name
  u30 ;; duration in days
  u100) ;; minimum sample size
```

### Recording Results

```clarity
;; Record experiment outcome
(contract-call? .sequential-analyzer record-result
  u1 ;; experiment-id
  true ;; success indicator
  u85) ;; metric value
```

### Checking Analysis

```clarity
;; Get current analysis status
(contract-call? .sequential-analyzer check-significance u1)
```

## Design Principles

1. **Simplicity**: Clean, focused contract design without unnecessary complexity
2. **Transparency**: All experiments and results are publicly auditable
3. **Immutability**: Historical data cannot be altered, ensuring integrity
4. **Modularity**: Three separate contracts with clear responsibilities
5. **No External Dependencies**: Self-contained logic without cross-contract calls or traits

## Security Considerations

- Input validation on all public functions
- Ownership checks for sensitive operations
- Prevention of double-spending or duplicate entries
- Safe arithmetic operations to prevent overflow

## Development Roadmap

- [x] Core contract structure
- [x] Basic experiment creation
- [x] Sequential analysis implementation
- [x] Counterfactual recording
- [ ] Advanced statistical methods
- [ ] Web interface integration
- [ ] Mobile app support
- [ ] Data export functionality

## Contributing

Contributions are welcome! Please ensure:
- All contracts pass `clarinet check`
- Tests are included for new features
- Code follows Clarity best practices
- Documentation is updated

## License

MIT License - See LICENSE file for details

## Support

For issues, questions, or contributions, please open an issue on GitHub.

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging the security and transparency of Bitcoin.
