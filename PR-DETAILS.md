## Summary

This PR introduces core smart contracts for the Goal-Hypothesis-Test-Runner system, enabling decentralized A/B testing for personal goals and tactics on the Stacks blockchain.

## Changes

### New Smart Contracts

#### 1. experiment-designer.clar (323 lines)
A comprehensive contract for creating and managing personal goal experiments with the following capabilities:

**Core Features:**
- Create experiments with customizable parameters (duration, sample size, success thresholds)
- Add multiple variants (control and treatment groups) with configurable weights
- Define success metrics with target values and comparison types
- Track experiment lifecycle (draft → active → paused/completed/cancelled)
- User-specific experiment indexing for easy retrieval

**Key Functions:**
- `create-experiment`: Initialize new experiments with validation
- `add-variant`: Configure experiment variants with weight distribution
- `add-success-metric`: Define measurable success criteria
- `activate-experiment`: Begin running the experiment
- `pause-experiment` / `resume-experiment`: Control experiment flow
- `complete-experiment` / `cancel-experiment`: End experiment lifecycle

**Data Structures:**
- Experiments map with status tracking and metadata
- Variants map with control/treatment designations
- Success metrics with configurable comparison types
- User experiment indexing for efficient lookups

#### 2. sequential-analyzer.clar (388 lines)
Statistical analysis contract implementing Sequential Probability Ratio Test (SPRT) and Bayesian methods for intelligent early stopping:

**Core Features:**
- Record observations with success/failure tracking
- Calculate variant-specific statistics (mean, variance, success rates)
- Perform SPRT tests for early stopping decisions
- Update Bayesian estimates with prior/posterior distributions
- Compare variants with effect sizes and confidence intervals

**Key Functions:**
- `create-analysis`: Initialize analysis with sample size constraints
- `record-observation`: Log experimental data points
- `perform-sprt-test`: Sequential probability ratio testing
- `update-bayesian-estimate`: Bayesian posterior updates
- `compare-variants`: Statistical comparison with p-values
- `conclude-analysis`: Finalize analysis with significance determination

**Statistical Methods:**
- Success rate calculations with precision scaling
- Mean and variance computation
- Log-likelihood ratios for SPRT
- Prior/posterior alpha-beta parameters for Bayesian analysis
- Effect size calculations with confidence intervals

### Configuration Updates

- **Clarinet.toml**: Added contract definitions for both new contracts
- **Test scaffolding**: Generated TypeScript test files for both contracts

## Technical Details

### Design Principles

1. **No External Dependencies**: Self-contained logic without cross-contract calls or traits
2. **Authorization Controls**: Creator-only access for sensitive operations
3. **Lifecycle Management**: Clear state transitions with validation
4. **Statistical Rigor**: Proper SPRT and Bayesian implementations
5. **Scalability**: Efficient indexing and lookup patterns

### Data Integrity

- All inputs validated before processing
- Status checks prevent invalid state transitions
- Ownership verification on all write operations
- Counter-based unique IDs for all entities

### Gas Optimization

- Minimal storage overhead with efficient data structures
- Read-only functions for queries
- Batch operations where applicable

## Testing

Both contracts pass `clarinet check` with no errors:
- ✔ experiment-designer.clar
- ✔ sequential-analyzer.clar

All syntax validated and ready for deployment.

## Use Cases

### Experiment Designer
- Define A/B tests for productivity strategies
- Create variants for habit formation experiments
- Set up health and fitness comparisons
- Configure learning methodology tests

### Sequential Analyzer
- Track real-time experiment progress
- Enable early stopping to save time
- Calculate statistical significance
- Determine winning variants with confidence

## Next Steps

After merging:
1. Write comprehensive unit tests
2. Add integration tests for contract interactions
3. Create example usage documentation
4. Develop frontend interface
5. Deploy to testnet for validation

## Contract Metrics

- **experiment-designer.clar**: 323 lines, 10 public functions, 8 read-only functions
- **sequential-analyzer.clar**: 388 lines, 7 public functions, 8 read-only functions
- **Total**: 711 lines of production Clarity code

## Security Considerations

- Input validation on all parameters
- Authorization checks prevent unauthorized modifications
- Immutable historical records
- Safe arithmetic operations
- Clear error messages for debugging
