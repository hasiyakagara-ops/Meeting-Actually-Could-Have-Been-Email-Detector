# Meeting Actually Could Have Been Email Detector

A smart contract system built on Stacks blockchain that retroactively analyzes meetings and converts unnecessary ones into concise communication formats.

## Overview

This project implements a decentralized solution for identifying low-value meetings and suggesting more efficient communication alternatives. Using on-chain logic, the system calculates information density, predicts meeting futility, and recommends appropriate communication medium downgrades.

## Purpose

In the modern workplace, countless hours are wasted in meetings that could have been emails, Slack messages, or simple status updates. This smart contract system provides:

- **Objective Analysis**: Quantifies meeting value through information density metrics
- **Predictive Insights**: Forecasts which brainstorming sessions will yield actionable outcomes
- **Communication Optimization**: Recommends the most efficient medium for each interaction
- **Transparent Records**: Immutable on-chain history of meeting evaluations

## Architecture

The system consists of two primary smart contracts:

### 1. Agenda Substance Analyzer (`agenda-substance-analyzer.clar`)
- Analyzes meeting agendas and calculates information density
- Evaluates topics, participants, and expected outcomes
- Recommends communication medium based on complexity scores
- Tracks historical meeting patterns and effectiveness

### 2. Brainstorm Session Futility Predictor (`brainstorm-session-futility-predictor.clar`)
- Predicts likelihood of generating actionable items
- Analyzes participant engagement patterns
- Evaluates topic specificity and goal clarity
- Provides futility scores and recommendations

## Key Features

- **Meeting Registration**: Submit meeting details on-chain for analysis
- **Automated Scoring**: Calculate information density and futility metrics
- **Medium Recommendations**: Get data-driven suggestions (email, Slack, meeting, etc.)
- **Historical Tracking**: Review past meetings and their actual vs. predicted outcomes
- **Reputation System**: Build credibility through accurate predictions
- **Decentralized Governance**: Community-driven threshold adjustments

## Smart Contract Functions

### Agenda Substance Analyzer
- `register-meeting`: Submit meeting details for analysis
- `calculate-density`: Compute information density score
- `recommend-medium`: Get optimal communication channel
- `get-meeting-analysis`: Retrieve analysis results
- `update-actual-outcome`: Record real meeting results

### Brainstorm Session Futility Predictor
- `register-brainstorm`: Submit brainstorming session details
- `predict-futility`: Calculate futility probability
- `get-prediction`: Retrieve prediction results
- `record-outcome`: Log actual session results
- `get-accuracy-stats`: View predictor performance metrics

## Technical Stack

- **Blockchain**: Stacks (Bitcoin L2)
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest + Clarinet SDK

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Meeting-Actually-Could-Have-Been-Email-Detector

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Development

```bash
# Start Clarinet console
clarinet console

# Deploy to devnet
clarinet integrate

# Run specific contract tests
npm test -- agenda-substance-analyzer
```

## Usage Example

```clarity
;; Register a meeting for analysis
(contract-call? .agenda-substance-analyzer register-meeting
  u1 ;; meeting-id
  "Q4 Planning Discussion"
  u5 ;; participant-count
  u60 ;; duration-minutes
  "Review quarterly goals"
)

;; Get analysis recommendation
(contract-call? .agenda-substance-analyzer get-meeting-analysis u1)
```

## Data Models

### Meeting Data
- Meeting ID (unique identifier)
- Title and description
- Participant count
- Duration
- Topics list
- Information density score
- Recommended medium

### Brainstorm Session Data
- Session ID (unique identifier)
- Topic specificity score
- Participant engagement history
- Goal clarity rating
- Futility probability
- Actual outcomes

## Metrics & Scoring

### Information Density Score
Calculated based on:
- Agenda clarity (0-100)
- Topic specificity (0-100)
- Expected decisions (0-10)
- Participant relevance (0-100)

### Futility Score
Factors include:
- Goal vagueness (higher = worse)
- Historical brainstorm success rate
- Topic complexity vs. time allocation
- Participant expertise alignment

## Security Considerations

- All contract functions include proper authorization checks
- Input validation prevents malicious data
- No cross-contract calls to minimize attack surface
- Immutable records ensure data integrity

## Testing

The project includes comprehensive test coverage:

```bash
# Run all tests
npm test

# Check contract syntax
clarinet check

# Run integration tests
clarinet test
```

## Roadmap

- [x] Core contract development
- [x] Meeting analysis logic
- [x] Futility prediction algorithm
- [ ] Frontend dashboard
- [ ] Integration with calendar APIs
- [ ] Machine learning model enhancement
- [ ] DAO governance implementation

## Contributing

Contributions are welcome! Please:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Contact

For questions, issues, or suggestions:
- Open an issue on GitHub
- Join our Discord community
- Follow us on Twitter

## Acknowledgments

Built with:
- Stacks blockchain ecosystem
- Clarinet development tools
- Hiro Platform resources

---

**Disclaimer**: This is a demonstration project. Meeting analysis should be one of many factors in communication decisions, not the sole determinant.
