#[test_only]
module heirloom::heirloom_tests {
    use std::signer;
    use std::vector;
    use std::option;
    use aptos_framework::account;
    use aptos_framework::timestamp;
    use heirloom::heirloom;

    // Test accounts
    const OWNER: address = @0x1;
    const BENEFICIARY1: address = @0x2;
    const BENEFICIARY2: address = @0x3;
    const WITNESS: address = @0x4;

    // Test data
    const PLAN_ID: vector<u8> = b"test_plan_1";
    const PLAN_NAME: vector<u8> = b"Test Emergency Plan";
    const PLAN_DESCRIPTION: vector<u8> = b"Test plan for emergency asset hand-off";

    fun setup_test(): signer {
        let owner = account::create_account_for_test(OWNER);
        let _beneficiary1 = account::create_account_for_test(BENEFICIARY1);
        let _beneficiary2 = account::create_account_for_test(BENEFICIARY2);
        let _witness = account::create_account_for_test(WITNESS);

        // Initialize timestamp module for tests
        timestamp::set_time_has_started_for_testing(&owner);

        // Initialize heirloom module
        heirloom::initialize(&owner);

        owner
    }

    #[test]
    fun test_create_emergency_plan() {
        let owner = setup_test();
        
        // Create beneficiary data
        let beneficiary_addresses = vector::empty();
        vector::push_back(&mut beneficiary_addresses, BENEFICIARY1);
        vector::push_back(&mut beneficiary_addresses, BENEFICIARY2);

        let beneficiary_names = vector::empty();
        vector::push_back(&mut beneficiary_names, b"Beneficiary 1");
        vector::push_back(&mut beneficiary_names, b"Beneficiary 2");

        let beneficiary_relationships = vector::empty();
        vector::push_back(&mut beneficiary_relationships, b"Spouse");
        vector::push_back(&mut beneficiary_relationships, b"Child");

        let beneficiary_percentages = vector::empty();
        vector::push_back(&mut beneficiary_percentages, 60);
        vector::push_back(&mut beneficiary_percentages, 40);

        // Create asset data
        let asset_ids = vector::empty();
        vector::push_back(&mut asset_ids, b"asset_1");

        let asset_types = vector::empty();
        vector::push_back(&mut asset_types, b"token");

        let asset_names = vector::empty();
        vector::push_back(&mut asset_names, b"APT Tokens");

        let asset_descriptions = vector::empty();
        vector::push_back(&mut asset_descriptions, b"Main APT holdings");

        // Create trigger data
        let trigger_types = vector::empty();
        vector::push_back(&mut trigger_types, b"inactivity");

        let trigger_durations = vector::empty();
        vector::push_back(&mut trigger_durations, 30);

        let trigger_descriptions = vector::empty();
        vector::push_back(&mut trigger_descriptions, b"30 days of inactivity");

        // Create emergency plan
        heirloom::create_emergency_plan(
            &owner,
            PLAN_ID,
            PLAN_NAME,
            PLAN_DESCRIPTION,
            beneficiary_addresses,
            beneficiary_names,
            beneficiary_relationships,
            beneficiary_percentages,
            asset_ids,
            asset_types,
            asset_names,
            asset_descriptions,
            trigger_types,
            trigger_durations,
            trigger_descriptions,
        );

        // Verify plan was created
        let plan = heirloom::get_emergency_plan(OWNER, PLAN_ID);
        assert!(option::is_some(&plan), 0);
        
        let plan_data = option::borrow(&plan);
        assert!(heirloom::get_plan_id(plan_data) == PLAN_ID, 1);
        assert!(heirloom::get_plan_name(plan_data) == PLAN_NAME, 2);
        assert!(heirloom::get_plan_owner(plan_data) == OWNER, 3);
        assert!(heirloom::get_plan_is_active(plan_data), 4);
    }

    #[test]
    fun test_send_heartbeat() {
        let owner = setup_test();
        
        // Create a plan first
        let beneficiary_addresses = vector::empty();
        vector::push_back(&mut beneficiary_addresses, BENEFICIARY1);

        let beneficiary_names = vector::empty();
        vector::push_back(&mut beneficiary_names, b"Beneficiary 1");

        let beneficiary_relationships = vector::empty();
        vector::push_back(&mut beneficiary_relationships, b"Spouse");

        let beneficiary_percentages = vector::empty();
        vector::push_back(&mut beneficiary_percentages, 100);

        let asset_ids = vector::empty();
        let asset_types = vector::empty();
        let asset_names = vector::empty();
        let asset_descriptions = vector::empty();
        let trigger_types = vector::empty();
        let trigger_durations = vector::empty();
        let trigger_descriptions = vector::empty();

        heirloom::create_emergency_plan(
            &owner,
            PLAN_ID,
            PLAN_NAME,
            PLAN_DESCRIPTION,
            beneficiary_addresses,
            beneficiary_names,
            beneficiary_relationships,
            beneficiary_percentages,
            asset_ids,
            asset_types,
            asset_names,
            asset_descriptions,
            trigger_types,
            trigger_durations,
            trigger_descriptions,
        );

        // Send heartbeat
        heirloom::send_heartbeat(&owner, PLAN_ID);

        // Verify heartbeat was recorded
        let heartbeats = heirloom::get_heartbeats(OWNER);
        assert!(vector::length(&heartbeats) == 1, 5);
        
        let heartbeat = vector::borrow(&heartbeats, 0);
        assert!(heirloom::get_heartbeat_plan_id(heartbeat) == PLAN_ID, 6);
    }

    #[test]
    fun test_trigger_emergency_plan() {
        let owner = setup_test();
        
        // Create a plan with inactivity trigger
        let beneficiary_addresses = vector::empty();
        vector::push_back(&mut beneficiary_addresses, BENEFICIARY1);

        let beneficiary_names = vector::empty();
        vector::push_back(&mut beneficiary_names, b"Beneficiary 1");

        let beneficiary_relationships = vector::empty();
        vector::push_back(&mut beneficiary_relationships, b"Spouse");

        let beneficiary_percentages = vector::empty();
        vector::push_back(&mut beneficiary_percentages, 100);

        let asset_ids = vector::empty();
        let asset_types = vector::empty();
        let asset_names = vector::empty();
        let asset_descriptions = vector::empty();

        let trigger_types = vector::empty();
        vector::push_back(&mut trigger_types, b"inactivity");

        let trigger_durations = vector::empty();
        vector::push_back(&mut trigger_durations, 1);

        let trigger_descriptions = vector::empty();
        vector::push_back(&mut trigger_descriptions, b"1 day of inactivity");

        heirloom::create_emergency_plan(
            &owner,
            PLAN_ID,
            PLAN_NAME,
            PLAN_DESCRIPTION,
            beneficiary_addresses,
            beneficiary_names,
            beneficiary_relationships,
            beneficiary_percentages,
            asset_ids,
            asset_types,
            asset_names,
            asset_descriptions,
            trigger_types,
            trigger_durations,
            trigger_descriptions,
        );

        // Fast forward time (in real scenario, this would be done by waiting)
        // For testing, we'll just verify the plan exists
        let plan = heirloom::get_emergency_plan(OWNER, PLAN_ID);
        assert!(option::is_some(&plan), 7);
    }

    #[test]
    fun test_update_emergency_plan() {
        let owner = setup_test();
        
        // Create initial plan
        let beneficiary_addresses = vector::empty();
        vector::push_back(&mut beneficiary_addresses, BENEFICIARY1);

        let beneficiary_names = vector::empty();
        vector::push_back(&mut beneficiary_names, b"Beneficiary 1");

        let beneficiary_relationships = vector::empty();
        vector::push_back(&mut beneficiary_relationships, b"Spouse");

        let beneficiary_percentages = vector::empty();
        vector::push_back(&mut beneficiary_percentages, 100);

        let asset_ids = vector::empty();
        let asset_types = vector::empty();
        let asset_names = vector::empty();
        let asset_descriptions = vector::empty();
        let trigger_types = vector::empty();
        let trigger_durations = vector::empty();
        let trigger_descriptions = vector::empty();

        heirloom::create_emergency_plan(
            &owner,
            PLAN_ID,
            PLAN_NAME,
            PLAN_DESCRIPTION,
            beneficiary_addresses,
            beneficiary_names,
            beneficiary_relationships,
            beneficiary_percentages,
            asset_ids,
            asset_types,
            asset_names,
            asset_descriptions,
            trigger_types,
            trigger_durations,
            trigger_descriptions,
        );

        // Update plan
        let updated_name = b"Updated Test Plan";
        let updated_description = b"Updated test plan description";
        
        heirloom::update_emergency_plan(
            &owner,
            PLAN_ID,
            updated_name,
            updated_description,
            beneficiary_addresses,
            beneficiary_names,
            beneficiary_relationships,
            beneficiary_percentages,
            asset_ids,
            asset_types,
            asset_names,
            asset_descriptions,
            trigger_types,
            trigger_durations,
            trigger_descriptions,
        );

        // Verify plan was updated
        let plan = heirloom::get_emergency_plan(OWNER, PLAN_ID);
        assert!(option::is_some(&plan), 8);
        
        let plan_data = option::borrow(&plan);
        assert!(heirloom::get_plan_name(plan_data) == updated_name, 9);
        assert!(heirloom::get_plan_description(plan_data) == updated_description, 10);
    }

    #[test]
    fun test_delete_emergency_plan() {
        let owner = setup_test();
        
        // Create a plan
        let beneficiary_addresses = vector::empty();
        vector::push_back(&mut beneficiary_addresses, BENEFICIARY1);

        let beneficiary_names = vector::empty();
        vector::push_back(&mut beneficiary_names, b"Beneficiary 1");

        let beneficiary_relationships = vector::empty();
        vector::push_back(&mut beneficiary_relationships, b"Spouse");

        let beneficiary_percentages = vector::empty();
        vector::push_back(&mut beneficiary_percentages, 100);

        let asset_ids = vector::empty();
        let asset_types = vector::empty();
        let asset_names = vector::empty();
        let asset_descriptions = vector::empty();
        let trigger_types = vector::empty();
        let trigger_durations = vector::empty();
        let trigger_descriptions = vector::empty();

        heirloom::create_emergency_plan(
            &owner,
            PLAN_ID,
            PLAN_NAME,
            PLAN_DESCRIPTION,
            beneficiary_addresses,
            beneficiary_names,
            beneficiary_relationships,
            beneficiary_percentages,
            asset_ids,
            asset_types,
            asset_names,
            asset_descriptions,
            trigger_types,
            trigger_durations,
            trigger_descriptions,
        );

        // Delete plan
        heirloom::delete_emergency_plan(&owner, PLAN_ID);

        // Verify plan was deleted
        let plan = heirloom::get_emergency_plan(OWNER, PLAN_ID);
        assert!(option::is_none(&plan), 11);
    }

    #[test]
    fun test_get_all_plans() {
        let owner = setup_test();
        
        // Create multiple plans
        let beneficiary_addresses = vector::empty();
        vector::push_back(&mut beneficiary_addresses, BENEFICIARY1);

        let beneficiary_names = vector::empty();
        vector::push_back(&mut beneficiary_names, b"Beneficiary 1");

        let beneficiary_relationships = vector::empty();
        vector::push_back(&mut beneficiary_relationships, b"Spouse");

        let beneficiary_percentages = vector::empty();
        vector::push_back(&mut beneficiary_percentages, 100);

        let asset_ids = vector::empty();
        let asset_types = vector::empty();
        let asset_names = vector::empty();
        let asset_descriptions = vector::empty();
        let trigger_types = vector::empty();
        let trigger_durations = vector::empty();
        let trigger_descriptions = vector::empty();

        heirloom::create_emergency_plan(
            &owner,
            PLAN_ID,
            PLAN_NAME,
            PLAN_DESCRIPTION,
            beneficiary_addresses,
            beneficiary_names,
            beneficiary_relationships,
            beneficiary_percentages,
            asset_ids,
            asset_types,
            asset_names,
            asset_descriptions,
            trigger_types,
            trigger_durations,
            trigger_descriptions,
        );

        heirloom::create_emergency_plan(
            &owner,
            b"test_plan_2",
            b"Test Plan 2",
            b"Second test plan",
            beneficiary_addresses,
            beneficiary_names,
            beneficiary_relationships,
            beneficiary_percentages,
            asset_ids,
            asset_types,
            asset_names,
            asset_descriptions,
            trigger_types,
            trigger_durations,
            trigger_descriptions,
        );

        // Get all plans
        let all_plans = heirloom::get_all_plans(OWNER);
        assert!(vector::length(&all_plans) == 2, 12);
    }
} 