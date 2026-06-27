# PowerShell script for Windows - Start Fabric Test Network
param(
    [switch]$SkipNetwork
)

$ErrorActionPreference = 'Stop'
$ProjectRoot = "D:\BlockChain\fabric-supply-chain"
$TestNetwork = "D:\BlockChain\fabric-samples\test-network"

Write-Host '=== Starting Fabric Test Network ===' -ForegroundColor Cyan

# Set Fabric environment
$env:FABRIC_LOGGING_SPEC = 'INFO'
$env:FABRIC_CFG_PATH = "$TestNetwork\config"

# Down existing network
Write-Host 'Stopping existing network...' -ForegroundColor Yellow
Set-Location $TestNetwork
docker exec -e "CORE_PEER_LOCALMSPID=OrdererMSP" -e "PATH=$env:PATH" \
    orderer.example.com rm -rf /var/hyperledger/production/orderer 2>&1 | Out-Null
docker exec -e "CORE_PEER_LOCALMSPID=Org1MSP" -e "PATH=$env:PATH" \
    peer0.org1.example.com rm -rf /var/hyperledger/production/peer 2>&1 | Out-Null
docker exec -e "CORE_PEER_LOCALMSPID=Org2MSP" -e "PATH=$env:PATH" \
    peer0.org2.example.com rm -rf /var/hyperledger/production/peer 2>&1 | Out-Null

# Remove CA containers if exist
docker rm -f ca.org1.example.com ca.org2.example.com 2>&1 | Out-Null

# Start network with CA
Write-Host 'Starting network with CA...' -ForegroundColor Yellow
./network.sh up createChannel -c mychannel -ca

# Deploy chaincode
Write-Host 'Deploying chaincode...' -ForegroundColor Yellow
./network.sh deployCC -ccn supplychain -ccp ../../fabric-supply-chain/chaincode -ccl javascript

Write-Host '=== Network Ready ===' -ForegroundColor Green
Write-Host 'Now run: npm run enroll in the gateway folder'