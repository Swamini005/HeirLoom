module heirloom::asset_manager {
    use std::signer;
    use std::vector;
    use aptos_framework::account;
    use aptos_framework::coin;
    use aptos_framework::event::{Self, EventHandle};
    use aptos_framework::timestamp;

    // Error codes
    const ENOT_AUTHORIZED: u64 = 1;
    const EINSUFFICIENT_BALANCE: u64 = 2;
    const EASSET_NOT_FOUND: u64 = 3;
    const EINVALID_TRANSFER: u64 = 4;

    // Structs
    struct AssetTransfer has store, drop, copy {
        from: address,
        to: address,
        asset_type: vector<u8>,
        asset_id: vector<u8>,
        amount: u64,
        timestamp: u64,
    }

    struct AssetManager has key {
        transfers: vector<AssetTransfer>,
        transfer_events: EventHandle<AssetTransferEvent>,
    }

    struct AssetTransferEvent has drop, store {
        from: address,
        to: address,
        asset_type: vector<u8>,
        asset_id: vector<u8>,
        amount: u64,
        timestamp: u64,
    }

    // Helper function to get current timestamp
    fun get_current_timestamp(): u64 {
        timestamp::now_seconds()
    }

    // Functions
    public entry fun initialize(account: &signer) {
        let account_addr = signer::address_of(account);
        
        if (!exists<AssetManager>(account_addr)) {
            move_to(account, AssetManager {
                transfers: vector::empty(),
                transfer_events: account::new_event_handle<AssetTransferEvent>(account),
            });
        };
    }

    public entry fun transfer_tokens<CoinType>(
        from: &signer,
        to: address,
        amount: u64,
    ) acquires AssetManager {
        let from_addr = signer::address_of(from);
        let coin = coin::withdraw<CoinType>(from, amount);
        coin::deposit(to, coin);

        // Record transfer
        let asset_manager = borrow_global_mut<AssetManager>(from_addr);
        let transfer = AssetTransfer {
            from: from_addr,
            to,
            asset_type: b"token",
            asset_id: b"",
            amount,
            timestamp: get_current_timestamp(),
        };

        vector::push_back(&mut asset_manager.transfers, transfer);

        // Emit event
        event::emit_event(&mut asset_manager.transfer_events, AssetTransferEvent {
            from: from_addr,
            to,
            asset_type: b"token",
            asset_id: b"",
            amount,
            timestamp: get_current_timestamp(),
        });
    }

    public entry fun transfer_nft(
        from: &signer,
        to: address,
        nft_id: vector<u8>,
    ) acquires AssetManager {
        let from_addr = signer::address_of(from);
        
        // TODO: Implement NFT transfer logic
        // This would depend on the specific NFT standard being used
        
        // Record transfer
        let asset_manager = borrow_global_mut<AssetManager>(from_addr);
        let transfer = AssetTransfer {
            from: from_addr,
            to,
            asset_type: b"nft",
            asset_id: nft_id,
            amount: 1,
            timestamp: get_current_timestamp(),
        };

        vector::push_back(&mut asset_manager.transfers, transfer);

        // Emit event
        event::emit_event(&mut asset_manager.transfer_events, AssetTransferEvent {
            from: from_addr,
            to,
            asset_type: b"nft",
            asset_id: nft_id,
            amount: 1,
            timestamp: get_current_timestamp(),
        });
    }

    // View functions
    #[view]
    public fun get_transfers(account_addr: address): vector<AssetTransfer> acquires AssetManager {
        if (!exists<AssetManager>(account_addr)) {
            return vector::empty();
        };

        let asset_manager = borrow_global<AssetManager>(account_addr);
        *&asset_manager.transfers
    }
} 