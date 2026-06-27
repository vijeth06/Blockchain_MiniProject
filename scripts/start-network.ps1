# PowerShell script to start Fabric network on Windows
$ErrorActionPreference = 'Stop'

# Check Docker is running
$dockerVersion = docker version --format '{{.Server.Version}}' 2>&1
if ($dockerVersion -match "error|Error") {
    Write-Error "Docker Desktop is not running. Please start Docker Desktop first."
    exit 1
}

# Paths
$TestNetwork = "D:\BlockChain\fabric-samples\test-network"
$Chaincode = "D:\BlockChain\fabric-supply-chain\chaincode"
$Channel = "mychannel"

Write-Host "=== Starting Hyperledger Fabric Test Network ===" -ForegroundColor Cyan

# Start CA containers first
Write-Host "Starting CA containers..." -ForegroundColor Yellow
docker compose -f "$TestNetwork\compose\compose-ca.yaml" up -d

# Wait for CAs
Start-Sleep -Seconds 5

# Start peer/orderer containers
Write-Host "Starting peer and orderer containers..." -ForegroundColor Yellow
docker compose -f "$TestNetwork\compose\compose-test-net.yaml" up -d

# Wait for network
Write-Host "Waiting for network to start (30s)..." -ForegroundColor Yellow
Start-Sleep -Seconds 30

# Check if containers are running
$running = docker ps --format '{{.Names}}' 2>&1
if ($running -notmatch "peer0\.org1|orderer\.example") {
    Write-Error "Network containers failed to start"
    docker ps -a --format '{{.Names}}\t{{.Status}}'
    exit 1
}

Write-Host "=== Network Ready ===" -ForegroundColor Green
Write-Host "Now run: npm run enroll in the gateway folder"