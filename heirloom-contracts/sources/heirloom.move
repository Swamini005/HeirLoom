module heirloom::heirloom {
    use std::signer;
    use std::vector;
    use std::option::{Self, Option};
    use std::timestamp;
    use aptos_framework::account;
    use aptos_framework::event::{Self, EventHandle};

    // Error codes
    const ENOT_AUTHORIZED: u64 = 1;
    const EPLAN_NOT_FOUND: u64 = 2;
    const EPLAN_ALREADY_EXISTS: u64 = 3;
    const EINVALID_BENEFICIARY: u64 = 4;
    const EINVALID_TRIGGER: u64 = 5;
    const EHEARTBEAT_TOO_EARLY: u64 = 6;
    const EPLAN_NOT_ACTIVE: u64 = 7;
    const EINSUFFICIENT_BALANCE: u64 = 8;
    const EINVALID_PERCENTAGE: u64 = 9;
    const EUNAUTHORIZED: u64 = 10;
    const EALREADY_CLAIMED: u64 = 11;
    const EINVALID_CLAIM: u64 = 12;
    const EINVALID_VERIFICATION: u64 = 13;

    // Structs
    struct Beneficiary has store, drop, copy {
        address: address,
        name: vector<u8>,
        relationship: vector<u8>,
        percentage: u64,
        is_active: bool,
        emergency_contact: vector<u8>, // Phone/email for emergency
        verification_required: bool,   // Whether additional verification is required
        has_claimed: bool,            // Whether this beneficiary has claimed their inheritance
    }

    struct Asset has store, drop, copy {
        id: vector<u8>,
        asset_type: vector<u8>, // "token", "nft", "document", "password"
        name: vector<u8>,
        description: vector<u8>,
        value: Option<u64>,
        metadata: vector<u8>,
        encrypted_data: vector<u8>,
        ipfs_hash: vector<u8>,
        access_instructions: vector<u8>, // Instructions for accessing the asset
        recovery_phrase: vector<u8>,     // Encrypted recovery phrase/keys
        is_encrypted: bool,              // Whether the asset data is encrypted
    }

    struct TriggerCondition has store, drop, copy {
        trigger_type: vector<u8>, // "inactivity", "witness", "manual"
        duration: Option<u64>, // days for inactivity
        witnesses: vector<address>,
        description: vector<u8>,
    }

    struct EmergencyPlan has store, copy, drop {
        id: vector<u8>,
        owner: address,
        name: vector<u8>,
        description: vector<u8>,
        beneficiaries: vector<Beneficiary>,
        assets: vector<Asset>,
        trigger_conditions: vector<TriggerCondition>,
        is_active: bool,
        created_at: u64,
        last_heartbeat: u64,
        next_heartbeat: u64,
        is_triggered: bool,              // Whether the plan has been triggered
        heartbeat_frequency: u64,        // How often heartbeats are required (in seconds)
        grace_period: u64,               // Grace period after missed heartbeat (in seconds)
        status: vector<u8>,              // Current status: "active", "triggered", "completed"
    }

    struct Heartbeat has store, drop, copy {
        id: vector<u8>,
        plan_id: vector<u8>,
        timestamp: u64,
        signature: vector<u8>,
        next_deadline: u64,
    }

    struct Witness has store, drop {
        address: address,
        name: vector<u8>,
        relationship: vector<u8>,
        is_verified: bool,
    }

    struct HeirloomStore has key {
        plans: vector<EmergencyPlan>,
        heartbeats: vector<Heartbeat>,
        witnesses: vector<Witness>,
        plan_events: EventHandle<PlanEvent>,
        heartbeat_events: EventHandle<HeartbeatEvent>,
        transfer_events: EventHandle<TransferEvent>,
        claim_events: EventHandle<ClaimEvent>,
    }

    // Events
    struct PlanEvent has drop, store {
        plan_id: vector<u8>,
        owner: address,
        event_type: vector<u8>, // "created", "updated", "deleted", "activated", "deactivated"
        timestamp: u64,
    }

    struct HeartbeatEvent has drop, store {
        plan_id: vector<u8>,
        owner: address,
        timestamp: u64,
        next_deadline: u64,
    }

    struct TransferEvent has drop, store {
        plan_id: vector<u8>,
        from: address,
        to: address,
        asset_id: vector<u8>,
        amount: u64,
        timestamp: u64,
    }

    // Emitted when a beneficiary claims after trigger
    struct ClaimEvent has drop, store {
        plan_id: vector<u8>,
        owner: address,
        claimant: address,
        percentage: u64,
        timestamp: u64,
    }

    // Functions
    public entry fun initialize(account: &signer) {
        let account_addr = signer::address_of(account);
        
        if (!exists<HeirloomStore>(account_addr)) {
            move_to(account, HeirloomStore {
                plans: vector::empty(),
                heartbeats: vector::empty(),
                witnesses: vector::empty(),
                plan_events: account::new_event_handle<PlanEvent>(account),
                heartbeat_events: account::new_event_handle<HeartbeatEvent>(account),
                transfer_events: account::new_event_handle<TransferEvent>(account),
                claim_events: account::new_event_handle<ClaimEvent>(account),
            });
        };
    }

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
    ) acquires HeirloomStore {
        let account_addr = signer::address_of(account);
        let heirloom_store = borrow_global_mut<HeirloomStore>(account_addr);

        // Check if plan already exists
        let plan_exists = false;
        let i = 0;
        while (i < vector::length(&heirloom_store.plans)) {
            let plan = vector::borrow(&heirloom_store.plans, i);
            if (plan.id == plan_id) {
                plan_exists = true;
                break;
            };
            i = i + 1;
        };

        assert!(!plan_exists, EPLAN_ALREADY_EXISTS);

        // Validate beneficiaries
        let total_percentage = 0;
        let j = 0;
        while (j < vector::length(&beneficiary_percentages)) {
            total_percentage = total_percentage + *vector::borrow(&beneficiary_percentages, j);
            j = j + 1;
        };
        assert!(total_percentage == 100, EINVALID_PERCENTAGE);

        // Create beneficiaries
        let beneficiaries = vector::empty();
        let k = 0;
        while (k < vector::length(&beneficiary_addresses)) {
            vector::push_back(&mut beneficiaries, Beneficiary {
                address: *vector::borrow(&beneficiary_addresses, k),
                name: *vector::borrow(&beneficiary_names, k),
                relationship: *vector::borrow(&beneficiary_relationships, k),
                percentage: *vector::borrow(&beneficiary_percentages, k),
                is_active: true,
                emergency_contact: b"", // Default empty contact
                verification_required: false, // Default no verification required
                has_claimed: false, // Default not claimed
            });
            k = k + 1;
        };

        // Create assets
        let assets = vector::empty();
        let l = 0;
        while (l < vector::length(&asset_ids)) {
            vector::push_back(&mut assets, Asset {
                id: *vector::borrow(&asset_ids, l),
                asset_type: *vector::borrow(&asset_types, l),
                name: *vector::borrow(&asset_names, l),
                description: *vector::borrow(&asset_descriptions, l),
                value: *vector::borrow(&asset_values, l),
                metadata: *vector::borrow(&asset_metadata, l),
                encrypted_data: *vector::borrow(&asset_encrypted_data, l),
                ipfs_hash: *vector::borrow(&asset_ipfs_hashes, l),
                access_instructions: *vector::borrow(&asset_access_instructions, l),
                recovery_phrase: *vector::borrow(&asset_recovery_phrases, l),
                is_encrypted: *vector::borrow(&asset_is_encrypted, l),
            });
            l = l + 1;
        };

        // Create trigger conditions
        let trigger_conditions = vector::empty();
        let m = 0;
        while (m < vector::length(&trigger_types)) {
            vector::push_back(&mut trigger_conditions, TriggerCondition {
                trigger_type: *vector::borrow(&trigger_types, m),
                duration: option::some(*vector::borrow(&trigger_durations, m)),
                witnesses: vector::empty(),
                description: *vector::borrow(&trigger_descriptions, m),
            });
            m = m + 1;
        };

        // Create new plan
        let new_plan = EmergencyPlan {
            id: plan_id,
            owner: account_addr,
            name,
            description,
            beneficiaries,
            assets,
            trigger_conditions,
            is_active: true,
            created_at: get_current_timestamp(),
            last_heartbeat: get_current_timestamp(),
            next_heartbeat: get_current_timestamp() + 30 * 24 * 60 * 60, // 30 days
            is_triggered: false, // Default not triggered
            heartbeat_frequency: 30 * 24 * 60 * 60, // Default 30 days in seconds
            grace_period: 7 * 24 * 60 * 60, // Default 7 days grace period in seconds
            status: b"active", // Default status is active
        };

        vector::push_back(&mut heirloom_store.plans, new_plan);

        // Emit event
        event::emit_event(&mut heirloom_store.plan_events, PlanEvent {
            plan_id,
            owner: account_addr,
            event_type: b"created",
            timestamp: get_current_timestamp(),
        });
    }

    public entry fun send_heartbeat(
        account: &signer,
        plan_id: vector<u8>,
    ) acquires HeirloomStore {
        let account_addr = signer::address_of(account);
        let heirloom_store = borrow_global_mut<HeirloomStore>(account_addr);

        // Find the plan
        let plan_index = find_plan_index(&heirloom_store.plans, plan_id);
        assert!(plan_index < vector::length(&heirloom_store.plans), EPLAN_NOT_FOUND);

        let plan = vector::borrow_mut(&mut heirloom_store.plans, plan_index);
        assert!(plan.owner == account_addr, ENOT_AUTHORIZED);
        assert!(plan.is_active, EPLAN_NOT_ACTIVE);

        let current_time = get_current_timestamp();
        assert!(current_time >= plan.next_heartbeat, EHEARTBEAT_TOO_EARLY);

        // Update heartbeat using the plan's heartbeat frequency
        plan.last_heartbeat = current_time;
        plan.next_heartbeat = current_time + plan.heartbeat_frequency;

        // Update status if plan was in grace period
        if (plan.status == b"grace_period") {
            plan.status = b"active";
        };

        // Create heartbeat record
        let heartbeat = Heartbeat {
            id: plan_id,
            plan_id,
            timestamp: current_time,
            signature: b"", // TODO: Implement actual signature
            next_deadline: plan.next_heartbeat,
        };

        vector::push_back(&mut heirloom_store.heartbeats, heartbeat);

        // Emit event
        event::emit_event(&mut heirloom_store.heartbeat_events, HeartbeatEvent {
            plan_id,
            owner: account_addr,
            timestamp: current_time,
            next_deadline: plan.next_heartbeat,
        });
    }

    public entry fun trigger_emergency_plan(
        account: &signer,
        plan_id: vector<u8>,
    ) acquires HeirloomStore {
        let account_addr = signer::address_of(account);
        let heirloom_store = borrow_global_mut<HeirloomStore>(account_addr);

        // Find the plan
        let plan_index = find_plan_index(&heirloom_store.plans, plan_id);
        assert!(plan_index < vector::length(&heirloom_store.plans), EPLAN_NOT_FOUND);

        let plan = vector::borrow_mut(&mut heirloom_store.plans, plan_index);
        assert!(plan.is_active, EPLAN_NOT_ACTIVE);
        assert!(!plan.is_triggered, EINVALID_TRIGGER);

        // Check if plan should be triggered (inactivity + grace period or witness confirmation)
        let should_trigger = check_trigger_conditions_with_grace(plan, account_addr);
        assert!(should_trigger, EINVALID_TRIGGER);

        // Store plan owner before deactivating
        let plan_owner = plan.owner;
        
        // Trigger plan
        plan.is_active = false;
        plan.is_triggered = true;
        plan.status = b"triggered";

        // Emit event first
        event::emit_event(&mut heirloom_store.plan_events, PlanEvent {
            plan_id,
            owner: plan_owner,
            event_type: b"triggered",
            timestamp: get_current_timestamp(),
        });

        // Transfer assets to beneficiaries (we'll do this in a separate function call)
        // For now, just emit transfer events
        let i = 0;
        while (i < vector::length(&plan.beneficiaries)) {
            let beneficiary = vector::borrow(&plan.beneficiaries, i);
            if (beneficiary.is_active && !beneficiary.has_claimed) {
                event::emit_event(&mut heirloom_store.transfer_events, TransferEvent {
                    plan_id: plan.id,
                    from: plan_owner,
                    to: beneficiary.address,
                    asset_id: b"",
                    amount: 0,
                    timestamp: get_current_timestamp(),
                });
            };
            i = i + 1;
        };
    }

    public entry fun update_emergency_plan(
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
    ) acquires HeirloomStore {
        let account_addr = signer::address_of(account);
        let heirloom_store = borrow_global_mut<HeirloomStore>(account_addr);

        // Find the plan
        let plan_index = find_plan_index(&heirloom_store.plans, plan_id);
        assert!(plan_index < vector::length(&heirloom_store.plans), EPLAN_NOT_FOUND);

        let plan = vector::borrow_mut(&mut heirloom_store.plans, plan_index);
        assert!(plan.owner == account_addr, ENOT_AUTHORIZED);

        // Create beneficiaries
        let beneficiaries = vector::empty();
        let k = 0;
        while (k < vector::length(&beneficiary_addresses)) {
            vector::push_back(&mut beneficiaries, Beneficiary {
                address: *vector::borrow(&beneficiary_addresses, k),
                name: *vector::borrow(&beneficiary_names, k),
                relationship: *vector::borrow(&beneficiary_relationships, k),
                percentage: *vector::borrow(&beneficiary_percentages, k),
                is_active: true,
                emergency_contact: b"", // Default empty contact
                verification_required: false, // Default no verification required
                has_claimed: false, // Default not claimed
            });
            k = k + 1;
        };

        // Create assets
        let assets = vector::empty();
        let l = 0;
        while (l < vector::length(&asset_ids)) {
            vector::push_back(&mut assets, Asset {
                id: *vector::borrow(&asset_ids, l),
                asset_type: *vector::borrow(&asset_types, l),
                name: *vector::borrow(&asset_names, l),
                description: *vector::borrow(&asset_descriptions, l),
                value: *vector::borrow(&asset_values, l),
                metadata: *vector::borrow(&asset_metadata, l),
                encrypted_data: *vector::borrow(&asset_encrypted_data, l),
                ipfs_hash: *vector::borrow(&asset_ipfs_hashes, l),
                access_instructions: *vector::borrow(&asset_access_instructions, l),
                recovery_phrase: *vector::borrow(&asset_recovery_phrases, l),
                is_encrypted: *vector::borrow(&asset_is_encrypted, l),
            });
            l = l + 1;
        };

        // Create trigger conditions
        let trigger_conditions = vector::empty();
        let m = 0;
        while (m < vector::length(&trigger_types)) {
            vector::push_back(&mut trigger_conditions, TriggerCondition {
                trigger_type: *vector::borrow(&trigger_types, m),
                duration: option::some(*vector::borrow(&trigger_durations, m)),
                witnesses: vector::empty(),
                description: *vector::borrow(&trigger_descriptions, m),
            });
            m = m + 1;
        };

        // Update plan
        plan.name = name;
        plan.description = description;
        plan.beneficiaries = beneficiaries;
        plan.assets = assets;
        plan.trigger_conditions = trigger_conditions;

        // Emit event
        event::emit_event(&mut heirloom_store.plan_events, PlanEvent {
            plan_id,
            owner: account_addr,
            event_type: b"updated",
            timestamp: get_current_timestamp(),
        });
    }

    public entry fun delete_emergency_plan(
        account: &signer,
        plan_id: vector<u8>,
    ) acquires HeirloomStore {
        let account_addr = signer::address_of(account);
        let heirloom_store = borrow_global_mut<HeirloomStore>(account_addr);

        // Find the plan
        let plan_index = find_plan_index(&heirloom_store.plans, plan_id);
        assert!(plan_index < vector::length(&heirloom_store.plans), EPLAN_NOT_FOUND);

        let plan = vector::borrow(&heirloom_store.plans, plan_index);
        assert!(plan.owner == account_addr, ENOT_AUTHORIZED);

        // Remove plan
        vector::remove(&mut heirloom_store.plans, plan_index);

        // Emit event
        event::emit_event(&mut heirloom_store.plan_events, PlanEvent {
            plan_id,
            owner: account_addr,
            event_type: b"deleted",
            timestamp: get_current_timestamp(),
        });
    }

    // Helper functions
    fun find_plan_index(plans: &vector<EmergencyPlan>, plan_id: vector<u8>): u64 {
        let i = 0;
        while (i < vector::length(plans)) {
            let plan = vector::borrow(plans, i);
            if (plan.id == plan_id) {
                return i;
            };
            i = i + 1;
        };
        vector::length(plans) // Return length if not found
    }

    fun check_trigger_conditions(plan: &EmergencyPlan, trigger_address: address): bool {
        let current_time = get_current_timestamp();
        
        // Check inactivity trigger
        if (current_time > plan.next_heartbeat) {
            return true;
        };

        // Check witness trigger
        let i = 0;
        while (i < vector::length(&plan.trigger_conditions)) {
            let condition = vector::borrow(&plan.trigger_conditions, i);
            if (condition.trigger_type == b"witness") {
                let j = 0;
                while (j < vector::length(&condition.witnesses)) {
                    let witness = *vector::borrow(&condition.witnesses, j);
                    if (witness == trigger_address) {
                        return true;
                    };
                    j = j + 1;
                };
            };
            i = i + 1;
        };

        false
    }

    // Helper function to get current timestamp
    fun get_current_timestamp(): u64 {
        timestamp::now_seconds()
    }

    // Helper: return (exists, index, percentage)
    fun find_beneficiary(beneficiaries: &vector<Beneficiary>, addr: address): (bool, u64, u64) {
        let i = 0;
        while (i < vector::length(beneficiaries)) {
            let b = vector::borrow(beneficiaries, i);
            if (b.address == addr) {
                return (true, i, b.percentage);
            };
            i = i + 1;
        };
        (false, 0, 0)
    }

    // Allow beneficiary to claim after plan is triggered.
    public entry fun claim(claimant: &signer, plan_owner: address, plan_id: vector<u8>) acquires HeirloomStore {
        let claimant_addr = signer::address_of(claimant);
        assert!(exists<HeirloomStore>(plan_owner), EPLAN_NOT_FOUND);

        let store = borrow_global_mut<HeirloomStore>(plan_owner);
        let idx = find_plan_index(&store.plans, plan_id);
        assert!(idx < vector::length(&store.plans), EPLAN_NOT_FOUND);

        let plan = vector::borrow_mut(&mut store.plans, idx);
        // Only after trigger
        assert!(!plan.is_active, EPLAN_NOT_ACTIVE);

        let (ok, _bi, percentage) = find_beneficiary(&plan.beneficiaries, claimant_addr);
        assert!(ok, ENOT_AUTHORIZED);

        // Emit claim event (demo - no escrow transfers here)
        event::emit_event(&mut store.claim_events, ClaimEvent {
            plan_id,
            owner: plan.owner,
            claimant: claimant_addr,
            percentage,
            timestamp: get_current_timestamp(),
        });
    }

    // View functions
    #[view]
    public fun get_emergency_plan(account_addr: address, plan_id: vector<u8>): Option<EmergencyPlan> acquires HeirloomStore {
        if (!exists<HeirloomStore>(account_addr)) {
            return option::none();
        };

        let heirloom_store = borrow_global<HeirloomStore>(account_addr);
        let i = 0;
        while (i < vector::length(&heirloom_store.plans)) {
            let plan = vector::borrow(&heirloom_store.plans, i);
            if (plan.id == plan_id) {
                return option::some(*plan);
            };
            i = i + 1;
        };
        option::none()
    }

    #[view]
    public fun get_all_plans(account_addr: address): vector<EmergencyPlan> acquires HeirloomStore {
        if (!exists<HeirloomStore>(account_addr)) {
            return vector::empty();
        };

        let heirloom_store = borrow_global<HeirloomStore>(account_addr);
        *&heirloom_store.plans
    }

    #[view]
    public fun get_heartbeats(account_addr: address): vector<Heartbeat> acquires HeirloomStore {
        if (!exists<HeirloomStore>(account_addr)) {
            return vector::empty();
        };

        let heirloom_store = borrow_global<HeirloomStore>(account_addr);
        *&heirloom_store.heartbeats
    }

    // Public getter functions for testing
    public fun get_plan_id(plan: &EmergencyPlan): vector<u8> {
        plan.id
    }

    public fun get_plan_name(plan: &EmergencyPlan): vector<u8> {
        plan.name
    }

    public fun get_plan_owner(plan: &EmergencyPlan): address {
        plan.owner
    }

    public fun get_plan_is_active(plan: &EmergencyPlan): bool {
        plan.is_active
    }

    public fun get_plan_description(plan: &EmergencyPlan): vector<u8> {
        plan.description
    }

    public fun get_heartbeat_plan_id(heartbeat: &Heartbeat): vector<u8> {
        heartbeat.plan_id
    }

    // Enhanced heartbeat function with frequency updates
    public entry fun update_heartbeat_frequency(
        account: &signer,
        plan_id: vector<u8>,
        new_frequency: u64,
    ) acquires HeirloomStore {
        let account_addr = signer::address_of(account);
        let heirloom_store = borrow_global_mut<HeirloomStore>(account_addr);

        let plan_index = find_plan_index(&heirloom_store.plans, plan_id);
        assert!(plan_index < vector::length(&heirloom_store.plans), EPLAN_NOT_FOUND);

        let plan = vector::borrow_mut(&mut heirloom_store.plans, plan_index);
        assert!(plan.owner == account_addr, ENOT_AUTHORIZED);
        assert!(plan.is_active, EPLAN_NOT_ACTIVE);

        // Update heartbeat frequency (minimum 1 day, maximum 365 days)
        assert!(new_frequency >= 24 * 60 * 60 && new_frequency <= 365 * 24 * 60 * 60, EINVALID_TRIGGER);
        plan.heartbeat_frequency = new_frequency;
        plan.next_heartbeat = plan.last_heartbeat + new_frequency;
    }

    // Enhanced trigger check with grace period
    fun check_trigger_conditions_with_grace(plan: &EmergencyPlan, account_addr: address): bool {
        let current_time = get_current_timestamp();
        
        // Check if heartbeat threshold exceeded (including grace period)
        let time_since_heartbeat = current_time - plan.last_heartbeat;
        let trigger_threshold = plan.heartbeat_frequency + plan.grace_period;
        
        // Trigger if heartbeat missed beyond grace period
        if (time_since_heartbeat > trigger_threshold) {
            return true
        };

        // Check if witness confirmed trigger
        let witness_confirmed = false;
        let i = 0;
        while (i < vector::length(&plan.trigger_conditions)) {
            let condition = vector::borrow(&plan.trigger_conditions, i);
            if (condition.trigger_type == b"witness_confirmation") {
                let j = 0;
                while (j < vector::length(&condition.witnesses)) {
                    let witness = *vector::borrow(&condition.witnesses, j);
                    if (witness == account_addr) {
                        witness_confirmed = true;
                        break
                    };
                    j = j + 1;
                };
                if (witness_confirmed) break;
            };
            i = i + 1;
        };

        if (witness_confirmed) {
            return true
        };

        false
    }

    // Enhanced claim function for beneficiaries
    public entry fun claim_inheritance(
        claimer: &signer,
        plan_owner: address,
        plan_id: vector<u8>,
        verification_code: vector<u8>,
    ) acquires HeirloomStore {
        let claimer_addr = signer::address_of(claimer);
        
        let heirloom_store = borrow_global_mut<HeirloomStore>(plan_owner);
        let plan_index = find_plan_index(&heirloom_store.plans, plan_id);
        assert!(plan_index < vector::length(&heirloom_store.plans), EPLAN_NOT_FOUND);

        let plan = vector::borrow_mut(&mut heirloom_store.plans, plan_index);
        assert!(plan.is_triggered, EINVALID_CLAIM);

        // Find beneficiary and verify
        let beneficiary_index = find_beneficiary_index(&plan.beneficiaries, claimer_addr);
        assert!(beneficiary_index < vector::length(&plan.beneficiaries), EUNAUTHORIZED);

        let beneficiary = vector::borrow_mut(&mut plan.beneficiaries, beneficiary_index);
        assert!(beneficiary.is_active, EUNAUTHORIZED);
        assert!(!beneficiary.has_claimed, EALREADY_CLAIMED);

        // Check verification if required
        if (beneficiary.verification_required) {
            // Simple verification check (in real implementation, this would be more sophisticated)
            assert!(vector::length(&verification_code) > 0, EINVALID_VERIFICATION);
        };

        // Mark as claimed
        beneficiary.has_claimed = true;

        // Emit claim event
        event::emit_event(&mut heirloom_store.transfer_events, TransferEvent {
            plan_id: plan.id,
            from: plan_owner,
            to: claimer_addr,
            asset_id: b"inheritance_claim",
            amount: beneficiary.percentage,
            timestamp: get_current_timestamp(),
        });
    }

    // Helper function to find beneficiary index
    fun find_beneficiary_index(beneficiaries: &vector<Beneficiary>, beneficiary_addr: address): u64 {
        let i = 0;
        while (i < vector::length(beneficiaries)) {
            let beneficiary = vector::borrow(beneficiaries, i);
            if (beneficiary.address == beneficiary_addr) {
                return i
            };
            i = i + 1;
        };
        vector::length(beneficiaries) // Return length if not found
    }
} 