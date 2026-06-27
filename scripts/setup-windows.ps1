# Final working PowerShell script for Windows
# Run this after enabling WSL integration in Docker Desktop settings

$ErrorActionPreference = 'Stop'

Write-Host "=== Checking Docker Desktop ===" -ForegroundColor Cyan
docker version --format '{{.Server.Version}}' 2>&1 | Out-Null
if ($LASTEXITCODE -ne 0) {
    Write-Host "Docker Desktop not running. Please start it first." -ForegroundColor Red
    exit 1
}

Write-Host "=== Using fabric-samples test-network ===" -ForegroundColor Cyan

# Clean up
docker rm -f ca.org1.example.com ca.org2.example.com orderer.example.com peer0.org1.example.com peer0.org2.example.com 2>&1 > $null

# Start network using compose files from fabric-samples
Set-Location "D:\BlockChain\fabric-samples\test-network\compose"
docker compose -f "compose-ca.yaml" up -d
Start-Sleep 3
docker compose -f "compose-test-net.yaml" up -d --remove-orphans

Write-Host "Waiting for network (30s)..." -ForegroundColor Yellow
Start-Sleep 30

# Check status
$containers = docker ps --format '{{.Names}}'
Write-Host "Running containers:"
$containers | Write-Host

# Create channel and deploy chaincode using fabric-tools container
Write-Host "=== Deploying chaincode ===" -ForegroundColor Cyan

docker run --rm `
    -v "D:\BlockChain\fabric-samples:/opt/fabric-samples" `
    -v "D:\BlockChain\fabric-supply-chain\chaincode:/opt/chaincode" `
    -w /opt/fabric-samples/test-network `
    --network fabric_test `
    hyperledger/fabric-tools:2.5 `
    bash -c "./network.sh createChannel -c mychannel && ./network.sh deployCC -ccn supplychain -ccp /opt/chaincode -ccl javascript"

Write-Host "=== Done! ===" -ForegroundColor Green