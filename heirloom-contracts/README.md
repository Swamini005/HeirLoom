# Heirloom Smart Contracts 🏛️⛓️

Aptos Move smart contracts for the Heirloom digital inheritance platform, providing secure, decentralized emergency planning and asset transfer capabilities.

## 🎯 Overview

The Heirloom smart contracts implement a comprehensive digital inheritance system on the Aptos blockchain, enabling users to create emergency plans that automatically transfer digital assets to beneficiaries based on configurable trigger conditions.

## 📋 Features

### 🏗️ Core Functionality
- **Emergency Plan Creation**: Deploy comprehensive inheritance plans
- **Heartbeat Monitoring**: Automated inactivity detection
- **Asset Management**: Support for diverse digital asset types
- **Beneficiary Management**: Flexible beneficiary configuration
- **Trigger Conditions**: Multiple activation mechanisms
- **Claim Processing**: Secure beneficiary inheritance claims

### 🔐 Security Features
- **Access Control**: Owner-only plan modifications
- **Percentage Validation**: Ensure 100% beneficiary allocation
- **Plan State Management**: Secure state transitions
- **Event Logging**: Complete audit trail
- **Witness Verification**: Multi-party confirmation system

## 🏗️ Architecture

### Module Structure
```
heirloom::heirloom
├── Structs
│   ├── EmergencyPlan      # Main plan configuration
│   ├── Beneficiary        # Heir information
│   ├── Asset             # Digital asset metadata
│   ├── TriggerCondition  # Activation conditions
│   ├── Heartbeat         # Activity records
│   └── HeirloomStore     # Account storage
├── Entry Functions
│   ├── initialize()      # Account setup
│   ├── create_emergency_plan()
│   ├── send_heartbeat()
│   ├── trigger_emergency_plan()
│   ├── claim_inheritance()
│   └── update_emergency_plan()
└── View Functions
    ├── get_emergency_plan()
    ├── get_all_plans()
    └── get_heartbeats()
```

## 📊 Data Structures

### EmergencyPlan
```move
struct EmergencyPlan has store, copy, drop {
    id: vector<u8>,                    // Unique plan identifier
    owner: address,                    // Plan creator address
    name: vector<u8>,                  // Plan display name
    description: vector<u8>,           // Plan description
    beneficiaries: vector<Beneficiary>, // List of heirs
    assets: vector<Asset>,             // Digital assets
    trigger_conditions: vector<TriggerCondition>, // Activation rules
    is_active: bool,                   // Plan status
    created_at: u64,                   // Creation timestamp
    last_heartbeat: u64,               // Last activity
    next_heartbeat: u64,               // Next required heartbeat
    is_triggered: bool,                // Activation status
    heartbeat_frequency: u64,          // Check-in interval (seconds)
    grace_period: u64,                 // Grace period (seconds)
    status: vector<u8>,                // Current status string
}
```

### Beneficiary
```move
struct Beneficiary has store, drop, copy {
    address: address,              // Beneficiary wallet address
    name: vector<u8>,             // Display name
    relationship: vector<u8>,     // Relationship to owner
    percentage: u64,              // Inheritance percentage (0-100)
    is_active: bool,              // Beneficiary status
    emergency_contact: vector<u8>, // Contact information
    verification_required: bool,   // Additional verification needed
    has_claimed: bool,            // Claim status
}
```

### Asset
```move
struct Asset has store, drop, copy {
    id: vector<u8>,                   // Asset identifier
    asset_type: vector<u8>,          // Type: "token", "nft", "document", "password"
    name: vector<u8>,                // Asset name
    description: vector<u8>,         // Asset description
    value: Option<u64>,              // Numeric value (optional)
    metadata: vector<u8>,            // Additional metadata
    encrypted_data: vector<u8>,      // Encrypted content
    ipfs_hash: vector<u8>,          // IPFS storage hash
    access_instructions: vector<u8>, // Access guide
    recovery_phrase: vector<u8>,     // Encrypted recovery data
    is_encrypted: bool,              // Encryption status
}
```

## 🔧 Core Functions

### Plan Management
```move
// Create new emergency plan
public entry fun create_emergency_plan(
    account: &signer,
    plan_id: vector<u8>,
    name: vector<u8>,
    description: vector<u8>,
    beneficiary_addresses: vector<address>,
    beneficiary_names: vector<vector<u8>>,
    beneficiary_relationships: vector<vector<u8>>,
    beneficiary_percentages: vector<u64>,
    asset_ids: vector<vector<u8>>,
    asset_types: vector<vector<u8>>,
    asset_names: vector<vector<u8>>,
    asset_descriptions: vector<vector<u8>>,
    asset_values: vector<Option<u64>>,
    asset_metadata: vector<vector<u8>>,
    asset_encrypted_data: vector<vector<u8>>,
    asset_ipfs_hashes: vector<vector<u8>>,
    asset_access_instructions: vector<vector<u8>>,
    asset_recovery_phrases: vector<vector<u8>>,
    asset_is_encrypted: vector<bool>,
    trigger_types: vector<vector<u8>>,
    trigger_durations: vector<u64>,
    trigger_descriptions: vector<vector<u8>>,
)
```

### Heartbeat System
```move
// Send heartbeat to maintain plan
public entry fun send_heartbeat(
    account: &signer,
    plan_id: vector<u8>,
)

// Update heartbeat frequency
public entry fun update_heartbeat_frequency(
    account: &signer,
    plan_id: vector<u8>,
    new_frequency: u64,
)
```

### Inheritance Claims
```move
// Beneficiary claims inheritance
public entry fun claim_inheritance(
    claimer: &signer,
    plan_owner: address,
    plan_id: vector<u8>,
    verification_code: vector<u8>,
)

// Trigger emergency plan
public entry fun trigger_emergency_plan(
    account: &signer,
    plan_id: vector<u8>,
)
```

## 🎮 Usage Examples

### 1. Initialize Account
```bash
aptos move run \
  --function-id 0xYOUR_ADDRESS::heirloom::initialize \
  --profile your-profile
```

### 2. Create Emergency Plan
```bash
aptos move run \
  --function-id 0xYOUR_ADDRESS::heirloom::create_emergency_plan \
  --args string:"plan_001" \
         string:"My Family Plan" \
         string:"Emergency inheritance plan for family" \
         address:0xBENEFICIARY_ADDRESS \
         ... \
  --profile your-profile
```

### 3. Send Heartbeat
```bash
aptos move run \
  --function-id 0xYOUR_ADDRESS::heirloom::send_heartbeat \
  --args string:"plan_001" \
  --profile your-profile
```

## 🚀 Deployment

### Prerequisites
- Aptos CLI installed
- Funded Aptos account
- Move.toml configured

### Compile Contracts
```bash
aptos move compile
```

### Deploy to Testnet
```bash
aptos move publish --profile testnet
```

### Deploy to Mainnet
```bash
aptos move publish --profile mainnet
```

## 🧪 Testing

### Run Unit Tests
```bash
aptos move test
```

### Test Specific Function
```bash
aptos move test --filter test_create_plan
```

### Integration Testing
```bash
# Test plan creation
aptos move run --function-id 0xADDRESS::heirloom::create_emergency_plan ...

# Verify plan exists
aptos move view --function-id 0xADDRESS::heirloom::get_emergency_plan ...
```

## 📊 Events

### PlanEvent
```move
struct PlanEvent has drop, store {
    plan_id: vector<u8>,
    owner: address,
    event_type: vector<u8>, // "created", "updated", "deleted", "triggered"
    timestamp: u64,
}
```

### HeartbeatEvent
```move
struct HeartbeatEvent has drop, store {
    plan_id: vector<u8>,
    owner: address,
    timestamp: u64,
    next_deadline: u64,
}
```

### ClaimEvent
```move
struct ClaimEvent has drop, store {
    plan_id: vector<u8>,
    owner: address,
    claimant: address,
    percentage: u64,
    timestamp: u64,
}
```

## ⚠️ Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 1 | ENOT_AUTHORIZED | Caller not authorized |
| 2 | EPLAN_NOT_FOUND | Plan does not exist |
| 3 | EPLAN_ALREADY_EXISTS | Plan ID already used |
| 4 | EINVALID_BENEFICIARY | Invalid beneficiary data |
| 5 | EINVALID_TRIGGER | Invalid trigger condition |
| 6 | EHEARTBEAT_TOO_EARLY | Heartbeat sent too early |
| 7 | EPLAN_NOT_ACTIVE | Plan is not active |
| 9 | EINVALID_PERCENTAGE | Percentages don't sum to 100 |
| 11 | EALREADY_CLAIMED | Inheritance already claimed |
| 12 | EINVALID_CLAIM | Invalid claim attempt |
| 13 | EINVALID_VERIFICATION | Verification failed |

## 🔒 Security Considerations

### Access Control
- Only plan owners can modify their plans
- Beneficiaries can only claim from triggered plans
- Witness verification for enhanced security

### Validation
- Beneficiary percentages must sum to 100%
- Heartbeat frequency limits (1 day - 365 days)
- Plan state transitions are controlled

### Best Practices
- Use strong encryption for sensitive data
- Regularly update heartbeats
- Test on testnet before mainnet deployment
- Keep private keys secure

## 📈 Gas Optimization

### Efficient Patterns
- Batch operations where possible
- Minimize storage operations
- Use appropriate data types
- Optimize loop structures

### Cost Estimates (Testnet)
- Plan Creation: ~0.007 APT
- Heartbeat: ~0.002 APT
- Plan Update: ~0.005 APT
- Claim: ~0.003 APT

## 🔧 Configuration

### Move.toml
```toml
[package]
name = "Heirloom"
version = "1.0.0"
upgrade_policy = "compatible"

[dependencies]
AptosFramework = { git = "https://github.com/aptos-labs/aptos-core.git", subdir = "aptos-move/framework/aptos-framework/", rev = "main" }

[addresses]
heirloom = "0xYOUR_CONTRACT_ADDRESS"
std = "0x1"
aptos_framework = "0x1"
```

## 🚀 Roadmap

### Current Features ✅
- Emergency plan creation and management
- Heartbeat monitoring system
- Asset storage and metadata
- Beneficiary management
- Basic claim processing

### Upcoming Features 🔄
- Multi-signature support
- Advanced encryption integration
- Cross-chain asset support
- Governance mechanisms
- Professional integrations

### Future Enhancements 📋
- Layer 2 scaling solutions
- Legal compliance automation
- Insurance integrations
- Enterprise features

## 🤝 Contributing

1. Fork the repository
2. Create feature branch
3. Write comprehensive tests
4. Follow Move coding standards
5. Submit pull request

## 📄 License

MIT License - see LICENSE file for details.

## 🆘 Support

- GitHub Issues for bugs
- Discussions for questions
- Security: Responsible disclosure via email

---

**Contract Address**: `0xd839b90e74e58b2f362c047e40cff83771ec39c9e54023c33327dc4bda5bebc5`

Built with ❤️ using Aptos Move
