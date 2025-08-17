#!/bin/bash

# Heirloom Smart Contract Deployment Script
# This script deploys the Heirloom contracts to Aptos testnet/mainnet

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
NETWORK=${1:-testnet}
PROFILE=${2:-default}

echo -e "${BLUE}🚀 Heirloom Smart Contract Deployment${NC}"
echo -e "${BLUE}=====================================${NC}"
echo -e "Network: ${YELLOW}$NETWORK${NC}"
echo -e "Profile: ${YELLOW}$PROFILE${NC}"
echo ""

# Check if Aptos CLI is installed
if ! command -v aptos &> /dev/null; then
    echo -e "${RED}❌ Aptos CLI is not installed. Please install it first:${NC}"
    echo "https://aptos.dev/tools/aptos-cli/install-cli/"
    exit 1
fi

# Check if we're in the right directory
if [ ! -f "Move.toml" ]; then
    echo -e "${RED}❌ Move.toml not found. Please run this script from the heirloom-contracts directory.${NC}"
    exit 1
fi

# Function to print step
print_step() {
    echo -e "${GREEN}✅ $1${NC}"
}

# Function to print error
print_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Function to print info
print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

# Step 1: Compile contracts
print_info "Step 1: Compiling contracts..."
if aptos move compile --named-addresses heirloom=_; then
    print_step "Contracts compiled successfully"
else
    print_error "Failed to compile contracts"
    exit 1
fi

# Step 2: Run tests
print_info "Step 2: Running tests..."
if aptos move test; then
    print_step "All tests passed"
else
    print_error "Tests failed"
    exit 1
fi

# Step 3: Get account address
print_info "Step 3: Getting account address..."
ACCOUNT_ADDRESS=$(aptos account list --profile $PROFILE | grep "Account Address" | awk '{print $3}')

if [ -z "$ACCOUNT_ADDRESS" ]; then
    print_error "Failed to get account address. Please check your profile configuration."
    exit 1
fi

echo -e "Account Address: ${YELLOW}$ACCOUNT_ADDRESS${NC}"

# Step 4: Deploy contracts
print_info "Step 4: Deploying contracts to $NETWORK..."
if aptos move publish \
    --profile $PROFILE \
    --named-addresses heirloom=$ACCOUNT_ADDRESS \
    --included-artifacts none; then
    print_step "Contracts deployed successfully"
else
    print_error "Failed to deploy contracts"
    exit 1
fi

# Step 5: Initialize module
print_info "Step 5: Initializing Heirloom module..."
if aptos move run \
    --profile $PROFILE \
    --function-id $ACCOUNT_ADDRESS::heirloom::initialize; then
    print_step "Heirloom module initialized successfully"
else
    print_error "Failed to initialize Heirloom module"
    exit 1
fi

# Step 6: Initialize asset manager
print_info "Step 6: Initializing Asset Manager module..."
if aptos move run \
    --profile $PROFILE \
    --function-id $ACCOUNT_ADDRESS::asset_manager::initialize; then
    print_step "Asset Manager module initialized successfully"
else
    print_error "Failed to initialize Asset Manager module"
    exit 1
fi

# Step 7: Verify deployment
print_info "Step 7: Verifying deployment..."
if aptos move run \
    --profile $PROFILE \
    --function-id $ACCOUNT_ADDRESS::heirloom::get_all_plans \
    --args address:$ACCOUNT_ADDRESS; then
    print_step "Deployment verified successfully"
else
    print_error "Failed to verify deployment"
    exit 1
fi

echo ""
echo -e "${GREEN}🎉 Heirloom Smart Contracts Deployed Successfully!${NC}"
echo ""
echo -e "${BLUE}📋 Deployment Summary:${NC}"
echo -e "  Network: ${YELLOW}$NETWORK${NC}"
echo -e "  Account: ${YELLOW}$ACCOUNT_ADDRESS${NC}"
echo -e "  Profile: ${YELLOW}$PROFILE${NC}"
echo ""
echo -e "${BLUE}🔗 Contract Addresses:${NC}"
echo -e "  Heirloom Module: ${YELLOW}$ACCOUNT_ADDRESS::heirloom${NC}"
echo -e "  Asset Manager: ${YELLOW}$ACCOUNT_ADDRESS::asset_manager${NC}"
echo ""
echo -e "${BLUE}📖 Next Steps:${NC}"
echo -e "  1. Update your frontend with the contract addresses"
echo -e "  2. Test the contracts with your frontend"
echo -e "  3. Monitor transactions on Aptos Explorer"
echo ""
echo -e "${BLUE}🔍 Explorer Links:${NC}"
if [ "$NETWORK" = "testnet" ]; then
    echo -e "  Testnet Explorer: ${YELLOW}https://explorer.aptoslabs.com/account/$ACCOUNT_ADDRESS?network=testnet${NC}"
else
    echo -e "  Mainnet Explorer: ${YELLOW}https://explorer.aptoslabs.com/account/$ACCOUNT_ADDRESS?network=mainnet${NC}"
fi
echo ""
echo -e "${GREEN}✨ Happy building!${NC}" 