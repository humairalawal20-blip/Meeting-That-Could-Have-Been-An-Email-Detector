# Meeting-That-Could-Have-Been-An-Email-Detector

An AI-powered calendar analyzer built on the Stacks blockchain that calculates hours lost to synchronous communication theater and quantifies the soul-crushing effect of modern meeting culture.

## Overview

This project implements a decentralized smart contract system to track, analyze, and report on meeting efficiency metrics. It aims to provide transparency and accountability in organizational communication patterns by storing immutable records of meeting analytics on the blockchain.

## Core Concepts

### The Problem

Modern workplace culture is plagued by excessive meetings that could have been handled asynchronously. This leads to:
- Lost productivity hours
- Zoom fatigue from back-to-back video calls
- Decreased actual decision-making time
- Employee burnout and reduced engagement

### The Solution

Meeting-That-Could-Have-Been-An-Email-Detector provides two core smart contracts that work together to:
1. Track the ratio of actual decisions made versus time spent on status updates and small talk
2. Accumulate and quantify the fatigue score from continuous video calls without breaks

## Smart Contracts

### 1. Actual-Decision-To-Talking-Ratio Contract

This contract monitors and records the effectiveness of meetings by:
- Recording meeting metadata (duration, participant count, decision count)
- Calculating the percentage of meeting time spent on actual decisions
- Tracking status update time versus decision-making time
- Providing analytics on meeting efficiency across teams and individuals

**Key Features:**
- Store meeting records with timestamps
- Calculate decision-to-talk ratios
- Query meeting efficiency by user, team, or time period
- Generate reports on meeting productivity trends

### 2. Zoom-Fatigue-Accumulation-Score Contract

This contract quantifies the cumulative effect of back-to-back video calls by:
- Tracking video call schedules and duration
- Identifying back-to-back calls with insufficient breaks
- Calculating fatigue scores based on call frequency and duration
- Recording break times (or lack thereof) between calls

**Key Features:**
- Monitor video call patterns for users
- Calculate fatigue accumulation scores
- Identify high-risk burnout patterns
- Provide recommendations for break insertion

## Technical Architecture

### Blockchain: Stacks
- Written in Clarity smart contract language
- Immutable record storage for meeting analytics
- Decentralized and transparent data handling

### Data Privacy
- User consent required for tracking
- Aggregate data publicly available
- Individual metrics protected by access controls

## Use Cases

1. **Personal Productivity**: Individuals can track their own meeting efficiency and fatigue levels
2. **Team Management**: Managers can identify inefficient meeting patterns and optimize schedules
3. **Organizational Health**: Companies can measure and improve meeting culture at scale
4. **Remote Work Optimization**: Identify and prevent Zoom fatigue in distributed teams

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Smart contract development tool
- Node.js and npm (for testing)
- Stacks wallet (for deployment)

### Installation

1. Clone the repository:
```bash
git clone https://github.com/humairalawal20-blip/Meeting-That-Could-Have-Been-An-Email-Detector.git
cd Meeting-That-Could-Have-Been-An-Email-Detector
```

2. Install dependencies:
```bash
npm install
```

3. Check contracts:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

### Development

The project structure follows Clarinet conventions:
```
.
├── contracts/
│   ├── actual-decision-to-talking-ratio.clar
│   └── zoom-fatigue-accumulation-score.clar
├── tests/
│   ├── actual-decision-to-talking-ratio.test.ts
│   └── zoom-fatigue-accumulation-score.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Contract Functions

### Actual-Decision-To-Talking-Ratio

- `record-meeting`: Store a new meeting record with decision metrics
- `get-meeting-stats`: Retrieve statistics for a specific meeting
- `calculate-user-efficiency`: Get efficiency metrics for a user
- `get-team-average`: Calculate team-wide meeting efficiency

### Zoom-Fatigue-Accumulation-Score

- `record-video-call`: Log a video call session
- `calculate-fatigue-score`: Compute fatigue accumulation for a user
- `identify-break-gaps`: Find insufficient breaks between calls
- `get-burnout-risk-level`: Assess burnout risk based on patterns

## Contributing

Contributions are welcome! Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet check`
5. Submit a pull request with clear description

## License

MIT License - See LICENSE file for details

## Acknowledgments

This project was created to address the real pain points of modern workplace communication culture and to demonstrate the potential of blockchain technology for improving organizational health and productivity.

## Contact

For questions or feedback, please open an issue on GitHub or contact the maintainers.

---

**Remember**: If this meeting could have been an email, it probably should have been. Let's build a better meeting culture together! 🚀
