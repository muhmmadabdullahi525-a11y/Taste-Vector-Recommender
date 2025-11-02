# Taste-Vector-Recommender

Maps your evolving aesthetic to new media before you know you want it.

## Overview

Taste-Vector-Recommender is a smart contract system built on the Stacks blockchain that learns and predicts your media preferences across music, films, and books. It creates a dynamic profile of your evolving tastes and recommends content that balances familiarity with discovery.

## System Architecture

The system consists of two core smart contracts:

### 1. style-embedding-index

This contract learns latent preferences across music, films, and reads by:
- Tracking user interactions with media items
- Building preference vectors based on user ratings and engagement
- Maintaining a multi-dimensional taste profile for each user
- Analyzing patterns across different media types to identify cross-domain preferences
- Storing embeddings that represent user aesthetic preferences

### 2. novelty-familiarity-mixer

This contract balances comfort picks with exploratory edges by:
- Calculating novelty scores for recommended items
- Weighing user comfort zones against discovery opportunities
- Adjusting recommendation strategies based on user exploration history
- Maintaining a dynamic balance parameter per user
- Ensuring recommendations don't become too predictable or too alien

## Key Features

- **Cross-Media Learning**: Understands preferences across music, film, and literature
- **Dynamic Profiles**: Adapts to evolving tastes over time
- **Smart Balancing**: Mixes familiar comfort with exciting discoveries
- **Decentralized Storage**: All preference data stored on-chain
- **Privacy-Focused**: Users control their own taste profiles
- **Prediction Engine**: Recommends content before you know you want it

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Vitest + Clarinet SDK

## Getting Started

### Prerequisites

- Clarinet CLI installed
- Node.js (v16 or higher)
- Git

### Installation

```bash
git clone <repository-url>
cd Taste-Vector-Recommender
npm install
```

### Running Tests

```bash
clarinet test
```

### Checking Contract Syntax

```bash
clarinet check
```

## Contract Interactions

### Recording User Preferences

Users can record their ratings and interactions with media items, which updates their taste vector in the style-embedding-index contract.

### Getting Recommendations

The system queries both contracts to generate personalized recommendations that balance exploration and comfort.

### Adjusting Discovery Settings

Users can tune how adventurous they want their recommendations to be through the novelty-familiarity-mixer contract.

## Use Cases

- **Music Discovery**: Find new artists that match your evolving taste
- **Film Recommendations**: Get movie suggestions that push boundaries while respecting preferences
- **Book Suggestions**: Discover literature aligned with your aesthetic evolution
- **Cross-Pollination**: Let your music taste inform book recommendations and vice versa

## Development

This project is structured for clarity and maintainability:

```
Taste-Vector-Recommender/
├── contracts/
│   ├── style-embedding-index.clar
│   └── novelty-familiarity-mixer.clar
├── tests/
├── settings/
└── Clarinet.toml
```

## Contributing

Contributions are welcome! Please feel free to submit issues and pull requests.

## License

MIT License

## Future Enhancements

- Integration with media APIs for real-time recommendations
- Machine learning model integration for enhanced prediction
- Social features for taste-sharing among users
- Analytics dashboard for visualizing taste evolution
- Multi-chain support for broader accessibility

---

*Built with ❤️ using Clarinet and Clarity*
