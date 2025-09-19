# Learning Material Marketplace Smart Contract

A decentralized marketplace for educational content built on the Stacks blockchain using Clarity smart contracts.

## Overview

This smart contract enables creators to publish educational content and earn from sales while providing a platform for learners to discover, purchase, and rate learning materials. The marketplace includes creator profiles, content management, purchasing mechanisms, and a rating system.

## Features

### Core Functionality
- **Content Creation**: Creators can publish educational materials with metadata and pricing
- **Content Purchase**: Users can buy access to educational content using STX tokens
- **Rating System**: Purchasers can rate and review content (1-5 stars)
- **Creator Profiles**: Detailed profiles with earnings tracking and reputation scores
- **Revenue Sharing**: Automatic distribution of earnings between creators and platform

### Platform Management
- **Configurable Platform Fees**: Adjustable fee structure (default 2.5%)
- **Content Moderation**: Creators can activate/deactivate their content
- **Price Management**: Dynamic pricing updates by content creators
- **Earnings Tracking**: Comprehensive analytics for creators and platform

## Contract Architecture

### Data Structures

#### Learning Content
```clarity
{
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: (string-ascii 50),
    price: uint,
    content-hash: (string-ascii 64),
    created-at: uint,
    is-active: bool,
    total-sales: uint,
    total-earnings: uint,
    average-rating: uint,
    total-ratings: uint,
    royalty-percentage: uint
}
```

#### Creator Profile
```clarity
{
    display-name: (string-ascii 50),
    bio: (string-ascii 300),
    total-content-created: uint,
    total-earnings: uint,
    reputation-score: uint,
    joined-at: uint
}
```

#### Content Purchase
```clarity
{
    purchased-at: uint,
    price-paid: uint
}
```

#### Content Rating
```clarity
{
    rating: uint,
    review: (string-ascii 200),
    created-at: uint
}
```

## Public Functions

### Creator Functions

#### `create-creator-profile`
Creates a new creator profile.
```clarity
(create-creator-profile (display-name (string-ascii 50)) (bio (string-ascii 300)))
```

#### `create-content`
Publishes new learning content to the marketplace.
```clarity
(create-content 
    (title (string-ascii 100))
    (description (string-ascii 500))
    (category (string-ascii 50))
    (price uint)
    (content-hash (string-ascii 64))
    (royalty-percentage uint))
```

#### `toggle-content-status`
Activates or deactivates content (creator only).
```clarity
(toggle-content-status (content-id uint))
```

#### `update-content-price`
Updates the price of existing content (creator only).
```clarity
(update-content-price (content-id uint) (new-price uint))
```

### Buyer Functions

#### `purchase-content`
Purchases access to learning content.
```clarity
(purchase-content (content-id uint))
```

#### `rate-content`
Rates and reviews purchased content.
```clarity
(rate-content (content-id uint) (rating uint) (review (string-ascii 200)))
```

### Administrative Functions

#### `set-platform-fee`
Updates the platform fee percentage (owner only).
```clarity
(set-platform-fee (new-fee uint))
```

#### `withdraw-platform-earnings`
Withdraws accumulated platform fees (owner only).
```clarity
(withdraw-platform-earnings (amount uint))
```

## Read-Only Functions

### Content Information
- `get-content`: Retrieves content details by ID
- `get-content-stats`: Gets sales and rating statistics
- `calculate-purchase-breakdown`: Shows price breakdown for purchases

### User Information
- `get-creator-profile`: Retrieves creator profile information
- `get-creator-earnings`: Gets total earnings for a creator
- `has-purchased-content`: Checks if user has purchased specific content
- `get-content-purchase`: Gets purchase details
- `get-content-rating`: Retrieves user's rating for content

### Platform Information
- `get-platform-fee-percentage`: Current platform fee rate
- `get-total-platform-earnings`: Total platform revenue
- `get-next-content-id`: Next available content ID

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | ERR_OWNER_ONLY | Function restricted to contract owner |
| 101 | ERR_NOT_FOUND | Requested resource not found |
| 102 | ERR_INSUFFICIENT_FUNDS | Insufficient balance for operation |
| 103 | ERR_UNAUTHORIZED | User not authorized for action |
| 104 | ERR_INVALID_PRICE | Price must be greater than zero |
| 105 | ERR_CONTENT_EXISTS | Content or profile already exists |
| 106 | ERR_ALREADY_PURCHASED | User has already purchased this content |
| 107 | ERR_INVALID_RATING | Rating must be between 1-5 |
| 108 | ERR_CANNOT_RATE_OWN_CONTENT | Creators cannot rate their own content |
| 109 | ERR_INVALID_ROYALTY | Royalty percentage exceeds maximum |
| 110 | ERR_CONTENT_NOT_ACTIVE | Content is not currently active |
| 111 | ERR_INVALID_INPUT | Invalid input parameters |

## Security Features

### Input Validation
- String length validation for all text inputs
- Price validation (must be positive)
- Rating validation (1-5 scale)
- Royalty percentage limits (maximum 20%)

### Access Controls
- Content creators can only modify their own content
- Users can only rate content they have purchased
- Administrative functions restricted to contract owner
- Prevention of self-rating by content creators

### Financial Security
- Automatic fee calculation and distribution
- Prevention of double purchases
- Secure STX token transfers
- Platform fee withdrawal controls

## Platform Economics

### Revenue Model
- Default platform fee: 2.5% of each sale
- Configurable by contract owner (maximum 10%)
- Remaining amount goes to content creator
- Optional creator royalties on resales

### Creator Incentives
- Direct earnings from content sales
- Reputation scoring system
- Profile-based discovery
- Sales analytics and tracking