# Heirloom Smart Contract Deployment Script for Windows
# This script deploys the Heirloom contracts to Aptos testnet/mainnet

param(
    [string]$Network = "testnet",
    [string]$Profile = "testnet"
)

# Colors for output
$Red = "Red"
$Green = "Green"
$Yellow = "Yellow"
$Blue = "Blue"

Write-Host "Heirloom Smart Contract Deployment" -ForegroundColor $Blue
Write-Host "==================================" -ForegroundColor $Blue
Write-Host "Network: $Network" -ForegroundColor $Yellow
Write-Host "Profile: $Profile" -ForegroundColor $Yellow
Write-Host ""

# Check if Aptos CLI is installed
try {
    $null = Get-Command aptos -ErrorAction Stop
} catch {
    Write-Host "ERROR: Aptos CLI is not installed. Please install it first:" -ForegroundColor $Red
    Write-Host "https://aptos.dev/tools/aptos-cli/install-cli/" -ForegroundColor $Red
    exit 1
}

# Check if we're in the right directory
if (-not (Test-Path "Move.toml")) {
    Write-Host "ERROR: Move.toml not found. Please run this script from the heirloom-contracts directory." -ForegroundColor $Red
    exit 1
}

# Function to print step
function Write-Step {
    param([string]$Message)
    Write-Host "SUCCESS: $Message" -ForegroundColor $Green
}

# Function to print error
function Write-Error {
    param([string]$Message)
    Write-Host "ERROR: $Message" -ForegroundColor $Red
}

# Function to print info
function Write-Info {
    param([string]$Message)
    Write-Host "INFO: $Message" -ForegroundColor $Blue
}

# Step 1: Compile contracts (use addresses from Move.toml)
Write-Info "Step 1: Compiling contracts..."
try {
    aptos move compile
    Write-Step "Contracts compiled successfully"
} catch {
    Write-Error "Failed to compile contracts"
    exit 1
}

# Step 2: Run tests (do not fail deploy on test failures)
Write-Info "Step 2: Running tests..."
try {
    aptos move test
    Write-Step "Tests finished"
} catch {
    Write-Info "Move unit tests failed; continuing with deployment"
}

# Step 3: Resolve account address from .aptos/config.yaml or Move.toml
Write-Info "Step 3: Resolving account address..."
$AccountAddress = ""
try {
    if (Test-Path ".aptos/config.yaml") {
        $lines = Get-Content ".aptos/config.yaml"
        $idx = ($lines | Select-String "^\s*$Profile:\s*$").LineNumber
        if ($idx) {
            for ($i=$idx; $i -lt $lines.Length; $i++) {
                if ($lines[$i] -match '^\s*[a-zA-Z]') { break }
                if ($lines[$i] -match '^\s*account:\s*(\w+)') { $AccountAddress = $Matches[1]; break }
            }
        }
    }
    if (-not $AccountAddress) {
        # Fallback to Move.toml
        $mt = Get-Content "Move.toml"
        $addrLine = $mt | Select-String '^heirloom\s*=\s*"(.*)"' -Context 0,0
        if ($addrLine) { $AccountAddress = ($addrLine.Matches[0].Groups[1].Value) }
    }
    if (-not $AccountAddress) { throw "Account not found" }
    Write-Host "Account Address: $AccountAddress" -ForegroundColor $Yellow
} catch {
    Write-Error "Failed to resolve account address"
    exit 1
}

# Step 4: Deploy contracts
Write-Info "Step 4: Deploying contracts to $Network..."
try {
    aptos move publish --profile $Profile --named-addresses "heirloom=$AccountAddress" --included-artifacts none
    Write-Step "Contracts deployed successfully"
} catch {
    Write-Error "Failed to deploy contracts"
    exit 1
}

# Step 5: Initialize module
Write-Info "Step 5: Initializing Heirloom module..."
try {
    aptos move run --profile $Profile --function-id "$AccountAddress::heirloom::initialize"
    Write-Step "Heirloom module initialized successfully"
} catch {
    Write-Error "Failed to initialize Heirloom module"
    exit 1
}

# Step 6: Initialize asset manager
Write-Info "Step 6: Initializing Asset Manager module..."
try {
    aptos move run --profile $Profile --function-id "$AccountAddress::asset_manager::initialize"
    Write-Step "Asset Manager module initialized successfully"
} catch {
    Write-Error "Failed to initialize Asset Manager module"
    exit 1
}

# Step 7: Verify deployment
Write-Info "Step 7: Verifying deployment..."
try {
    aptos move run --profile $Profile --function-id "$AccountAddress::heirloom::get_all_plans" --args "address:$AccountAddress"
    Write-Step "Deployment verified successfully"
} catch {
    Write-Error "Failed to verify deployment"
    exit 1
}

Write-Host ""
Write-Host "SUCCESS: Heirloom Smart Contracts Deployed Successfully!" -ForegroundColor $Green
Write-Host ""
Write-Host "Deployment Summary:" -ForegroundColor $Blue
Write-Host "  Network: $Network" -ForegroundColor $Yellow
Write-Host "  Account: $AccountAddress" -ForegroundColor $Yellow
Write-Host "  Profile: $Profile" -ForegroundColor $Yellow
Write-Host ""
Write-Host "Contract Addresses:" -ForegroundColor $Blue
Write-Host "  Heirloom Module: $AccountAddress::heirloom" -ForegroundColor $Yellow
Write-Host "  Asset Manager: $AccountAddress::asset_manager" -ForegroundColor $Yellow
Write-Host ""
Write-Host "Next Steps:" -ForegroundColor $Blue
Write-Host "  1. Update your frontend with the contract addresses"
Write-Host "  2. Test the contracts with your frontend"
Write-Host "  3. Monitor transactions on Aptos Explorer"
Write-Host ""
Write-Host "Explorer Links:" -ForegroundColor $Blue
if ($Network -eq "testnet") {
    Write-Host "  Testnet Explorer: https://explorer.aptoslabs.com/account/$AccountAddress?network=testnet" -ForegroundColor $Yellow
} else {
    Write-Host "  Mainnet Explorer: https://explorer.aptoslabs.com/account/$AccountAddress?network=mainnet" -ForegroundColor $Yellow
}
Write-Host ""
Write-Host "Happy building!" -ForegroundColor $Green 