# 🍽️ Tokenized Dining Memberships

A Clarity smart contract that enables restaurants to issue NFT memberships with exclusive perks and benefits.

## 🎯 Overview

This smart contract allows restaurants to create tokenized membership programs where customers can:
- 🎫 Purchase NFT memberships with different tiers
- 🥇 Access exclusive perks (priority booking, private menus, price locks)
- 💳 Use benefits and track usage
- 🔄 Transfer memberships to other users

## ✨ Features

### Restaurant Management
- 🏪 Register restaurants on the platform
- 👑 Set restaurant owners and permissions
- 🔧 Create custom membership tiers
- ❌ Deactivate restaurants when needed

### Membership Tiers
- 🏷️ Custom tier names and pricing
- ⏰ Configurable membership duration
- 🎁 Benefit limits per membership
- 🚀 Priority booking access
- 🍾 Private menu access
- 🔒 Price-lock guarantees
- 💰 Percentage discounts

### NFT Functionality
- 🎨 Standard NFT implementation
- 🔄 Transfer between users
- ⏳ Expiration tracking
- 📊 Usage analytics

## 🚀 Usage

### For Restaurant Owners

#### Register Your Restaurant
```clarity
(contract-call? .Tokenized-Dining-Memberships register-restaurant "My Restaurant")
```

#### Create Membership Tiers
```clarity
(contract-call? .Tokenized-Dining-Memberships create-membership-tier
  u1    ;; restaurant-id
  u1    ;; tier level
  "Gold Member"  ;; tier name
  u1000000  ;; price in microSTX
  u52560  ;; duration in blocks (~1 year)
  u12     ;; max benefits per membership
  true    ;; priority booking
  true    ;; private menu access
  true    ;; price lock
  u15     ;; 15% discount
)
```

### For Customers

#### Purchase Membership
```clarity
(contract-call? .Tokenized-Dining-Memberships mint-membership
  u1  ;; restaurant-id
  u1  ;; tier
  'SP123...  ;; recipient principal
)
```

#### Use Benefits
```clarity
(contract-call? .Tokenized-Dining-Memberships use-benefit u1)  ;; token-id
```

#### Transfer Membership
```clarity
(contract-call? .Tokenized-Dining-Memberships transfer-membership
  u1  ;; token-id
  tx-sender  ;; current owner
  'SP456...  ;; new owner
)
```

## 📖 Read-Only Functions

### Check Membership Status
```clarity
(contract-call? .Tokenized-Dining-Memberships is-membership-valid u1)
(contract-call? .Tokenized-Dining-Memberships get-membership-benefits-remaining u1)
```

### Check Perks
```clarity
(contract-call? .Tokenized-Dining-Memberships has-priority-booking u1)
(contract-call? .Tokenized-Dining-Memberships has-private-menu u1)
(contract-call? .Tokenized-Dining-Memberships has-price-lock u1)
(contract-call? .Tokenized-Dining-Memberships get-discount-percent u1)
```

### Get Information
```clarity
(contract-call? .Tokenized-Dining-Memberships get-membership-info u1)
(contract-call? .Tokenized-Dining-Memberships get-restaurant-info u1)
(contract-call? .Tokenized-Dining-Memberships get-restaurant-by-name "My Restaurant")
```

## 🏗️ Development

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks blockchain knowledge

### Testing
```bash
clarinet check
clarinet test
```

### Deployment
```bash
clarinet deploy --testnet
```

## 📋 Contract Structure

### Data Maps
- `restaurants`: Restaurant registration and info
- `membership-data`: Individual membership details
- `membership-tiers`: Tier configurations per restaurant
- `restaurant-names`: Name to ID mapping

### Key Functions
- `register-restaurant`: Add new restaurants
- `mint-membership`: Issue new memberships
- `use-benefit`: Track benefit usage
- `create-membership-tier`: Configure membership levels

## 🔐 Security Features

- Owner-only restaurant registration
- Restaurant owner permissions for tier management
- Membership expiration validation
- Benefit usage limits
- Payment verification before minting

## 🎁 Membership Benefits

| Feature | Description |
|---------|-------------|
| 🚀 Priority Booking | Skip the waitlist for reservations |
| 🍾 Private Menu | Access to exclusive menu items |
| 🔒 Price Lock | Protection from price increases |
| 💰 Discounts | Percentage discounts on orders |

## 📄 License

MIT License - feel free to fork and customize for your restaurant!
