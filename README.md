# Extroversion-Aspiration-Reality-Checker

## Overview

The Extroversion-Aspiration-Reality-Checker is a sophisticated smart contract system built on the Stacks blockchain that predicts the inevitable evolution from enthusiastic event acceptance to last-minute excuse generation and couch-based regret cycles. This system leverages behavioral psychology patterns to model the classic introvert/extrovert social energy dynamics.

## System Description

This project consists of two main smart contracts that work together to analyze and predict social behavior patterns:

### Core Functionality

The system tracks the psychological phenomenon where individuals:
1. **Planning Phase**: Enthusiastically accept social invitations during high-energy periods (typically Tuesday planning sessions)
2. **Reality Phase**: Experience social battery depletion as events approach (Friday evening reality check)
3. **Decision Phase**: Generate last-minute excuses and retreat to comfort zones
4. **Reflection Phase**: Experience cycles of regret and social anxiety

## Smart Contracts

### 1. Energy Level Overestimation Tracker (`energy-level-overestimation-tracker`)

**Purpose**: Calculates the gap between Tuesday planning enthusiasm and Friday evening social battery depletion.

**Key Features**:
- Tracks user energy predictions vs. actual energy levels
- Calculates overestimation patterns over time
- Provides historical analysis of energy forecasting accuracy
- Implements predictive algorithms for future energy states

**Data Structures**:
- User energy profiles with historical data
- Weekly energy pattern tracking
- Overestimation metrics and statistics
- Predictive model parameters

### 2. FOMO vs JOMO Oscillation Analyzer (`fomo-vs-jomo-oscillation-analyzer`)

**Purpose**: Models the emotional whiplash between fear of missing out (FOMO) and the joy of staying home in pajamas (JOMO).

**Key Features**:
- Tracks emotional state transitions between FOMO and JOMO
- Analyzes oscillation patterns and frequency
- Predicts optimal decision-making windows
- Calculates satisfaction scores for different choices

**Data Structures**:
- Emotional state history and transitions
- FOMO/JOMO intensity measurements
- Decision outcome tracking
- Satisfaction correlation analysis

## Technical Architecture

### Blockchain Platform
- **Platform**: Stacks Blockchain
- **Language**: Clarity Smart Contract Language
- **Development Framework**: Clarinet

### Contract Design Principles
- **Modularity**: Each contract handles specific behavioral aspects
- **Data Integrity**: Immutable tracking of behavioral patterns
- **Privacy**: User data is pseudonymous and secure
- **Scalability**: Efficient data structures for long-term tracking

## Use Cases

1. **Personal Behavior Analysis**: Users can track their own social energy patterns
2. **Social Planning**: Groups can optimize event scheduling based on collective energy predictions
3. **Mental Health Insights**: Understanding personal social battery patterns for better self-care
4. **Research Applications**: Aggregate data for behavioral psychology research (anonymized)

## Installation & Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) development environment
- Node.js and npm
- Git

### Getting Started

```bash
# Clone the repository
git clone https://github.com/babahadiza94-droid/Extroversion-Aspiration-Reality-Checker.git

# Navigate to project directory
cd Extroversion-Aspiration-Reality-Checker

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

## Development

### Project Structure
```
├── contracts/
│   ├── energy-level-overestimation-tracker.clar
│   └── fomo-vs-jomo-oscillation-analyzer.clar
├── tests/
├── settings/
├── Clarinet.toml
├── package.json
└── README.md
```

### Contract Validation
```bash
# Validate all contracts
clarinet check

# Run specific contract tests
clarinet test tests/energy-level-overestimation-tracker_test.ts
clarinet test tests/fomo-vs-jomo-oscillation-analyzer_test.ts
```

## API Documentation

### Energy Level Overestimation Tracker

#### Public Functions
- `record-energy-prediction`: Records user's predicted energy level
- `record-actual-energy`: Records actual energy level at event time
- `get-overestimation-score`: Returns user's overestimation pattern score
- `get-historical-data`: Retrieves user's energy tracking history

#### Read-Only Functions
- `calculate-accuracy`: Computes prediction accuracy percentage
- `get-user-profile`: Returns comprehensive user energy profile
- `predict-future-energy`: AI-powered energy level prediction

### FOMO vs JOMO Oscillation Analyzer

#### Public Functions
- `record-emotional-state`: Logs current FOMO/JOMO state
- `record-decision-outcome`: Tracks decision and satisfaction
- `update-oscillation-pattern`: Updates user's oscillation frequency
- `get-recommendation`: Returns optimal decision recommendation

#### Read-Only Functions
- `analyze-pattern`: Analyzes user's FOMO/JOMO patterns
- `calculate-satisfaction`: Computes satisfaction scores
- `predict-next-state`: Predicts next emotional state transition

## Testing

The project includes comprehensive test suites for both contracts:

- Unit tests for individual functions
- Integration tests for contract interactions
- Edge case validation
- Performance benchmarks

## Contributing

1. Fork the repository
2. Create a feature branch
3. Implement your changes with tests
4. Run `clarinet check` to validate syntax
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Behavioral Psychology Background

This system is inspired by well-documented psychological phenomena:

- **Social Battery Theory**: The concept that introverts have limited social energy
- **Planning Fallacy**: Tendency to underestimate time, costs, and risks of future actions
- **FOMO Psychology**: Modern anxiety related to missing social experiences
- **JOMO Movement**: Counter-movement celebrating the joy of missing out

## Roadmap

### Phase 1 (Current)
- Core contract implementation
- Basic tracking functionality
- Initial testing suite

### Phase 2 (Future)
- Machine learning integration
- Social network analysis features
- Mobile application interface
- Advanced analytics dashboard

### Phase 3 (Long-term)
- Cross-platform integration
- Research partnership opportunities
- AI-powered recommendations
- Community features

## Support

For questions, issues, or contributions:
- GitHub Issues: [Project Issues](https://github.com/babahadiza94-droid/Extroversion-Aspiration-Reality-Checker/issues)
- Documentation: [Clarity Language Guide](https://docs.stacks.co/clarity)
- Community: [Stacks Discord](https://discord.gg/stacks)

---

*"Understanding the gap between our social aspirations and reality is the first step toward making better decisions about our social energy."*