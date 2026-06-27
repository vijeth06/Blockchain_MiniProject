# Combined script: Start Fabric network + deploy chaincode
# Run from D:\BlockChain\fabric-supply-chain

$ErrorActionPreference = 'SilentlyContinue'

# Check Docker is running
$dockerVersion = docker version --format '{{.Server.Version}}' 2>&1
if ($dockerVersion -match "error|Error|Cannot") {
    Write-Host "Docker Desktop is not running. Please start Docker Desktop first." -ForegroundColor Yellow
    exit 1
}

$TestNetwork = "D:\BlockChain\fabric-samples\test-network"
$Channel = "mychannel"

Write-Host "=== Starting Fabric Network ===" -ForegroundColor Cyan

# Clean up any leftover containers (ignore errors)
$null = docker rm -f ca_org1 ca_org2 orderer.example.com peer0.org1.example.com peer0.org2.example.com 2>&1

# Start CA containers
docker compose -f "$TestNetwork\compose\compose-ca.yaml" up -d 2>&1
Start-Sleep 3

# Start peer/orderer containers
docker compose -f "$TestNetwork\compose\compose-test-net.yaml" up -d --remove-orphans 2>&1

Write-Host "Waiting 30s for containers to start..." -ForegroundColor Yellow
Start-Sleep 30

# Verify containers are running
$containers = docker ps --format '{{.Names}}' 2>&1
if ($containers -notmatch "orderer\.example\.com|peer0\.org1") {
    Write-Error "Containers not running - check Docker status"
    docker ps -a --format '{{.Names}}\t{{.Status}}'
    exit 1
}

Write-Host "=== Creating channel ===" -ForegroundColor Cyan

# Create channel using fabric-tools
$CreateChannelScript = @"
cd /opt/fabric-samples/test-network
export FABRIC_CFG_PATH=/etc/hyperledger/fabric
export PATH=/opt/fabric-samples/bin:\$PATH
export CORE_PEER_LOCALMSPID=Org1MSP
export CORE_PEER_TLS_ROOTCERT_FILE=/opt/fabric-samples/test-network/organizations/peerOrganizations/org1.example.com/tlsca/tlsca.org1.example.com-cert.pem
export CORE_PEER_MSPCONFIGPATH=/opt/fabric-samples/test-network/organizations/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp
export CORE_PEER_ADDRESS=localhost:7051
export CORE_PEER_TLS_ENABLED=true
peer channel create -o localhost:7050 --cafile /opt/fabric-samples/test-network/organizations/ordererOrganizations/example.com/tlsca/tlsca.example.com-cert.pem -c mychannel -f /opt/fabric-samples/test-network/channel-artifacts/mychannel.tx --outputBlock mychannel.block
peer channel join -b mychannel.block
"@

docker run --rm `
    -v "//d/BlockChain/fabric-samples:/opt/fabric-samples" `
    -v "//d/BlockChain/fabric-samples/test-network/config:/etc/hyperledger/fabric" `
    -w /opt/fabric-samples/test-network `
    --network fabric_test `
    hyperledger/fabric-tools:2.5 sh -c "$CreateChannelScript"

Write-Host "=== Deploying chaincode ===" -ForegroundColor Cyan

$DeployScript = @"
cd /opt/fabric-samples/test-network
export PATH=/opt/fabric-samples/bin:\$PATH
export FABRIC_CFG_PATH=/etc/hyperledger/fabric
./network.sh deployCC -ccn supplychain -ccp /opt/chaincode -ccl javascript
"@

docker run --rm `
    -v "//d/BlockChain/fabric-samples:/opt/fabric-samples" `
    -v "//d/BlockChain/fabric-supply-chain/chaincode:/opt/chaincode" `
    -v "//d/BlockChain/fabric-samples/test-network/config:/etc/hyperledger/fabric" `
    -w /opt/fabric-samples/test-network `
    --network fabric_test `
    hyperledger/fabric-tools:2.5 sh -c "$DeployScript"

Write-Host "=== Done! ===" -ForegroundColor Green
Write-Host "Run 'npm start' in gateway folder to start the API"