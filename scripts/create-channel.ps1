# Create channel and join both peers using fabric-tools container
# Prerequisite: start-network.ps1 (or network.sh up -ca) must have already run
$ErrorActionPreference = 'Stop'

$FabricSamples = "D:\BlockChain\fabric-samples"
$Channel = "mychannel"

Write-Host "=== Creating channel: $Channel ===" -ForegroundColor Cyan

# Verify peer containers are running
$running = docker ps --format '{{.Names}}' 2>&1
if ($running -notmatch "peer0\.org1") {
    Write-Error "peer0.org1.example.com is not running. Run start-network.ps1 first."
    exit 1
}

$Script = @"
set -e
export PATH=/opt/fabric-samples/bin:\$PATH
export FABRIC_CFG_PATH=/opt/fabric-samples/test-network/configtx

cd /opt/fabric-samples/test-network

# --- Org1 peer join ---
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_LOCALMSPID=Org1MSP
export CORE_PEER_TLS_ROOTCERT_FILE=/opt/fabric-samples/test-network/organizations/peerOrganizations/org1.example.com/tlsca/tlsca.org1.example.com-cert.pem
export CORE_PEER_MSPCONFIGPATH=/opt/fabric-samples/test-network/organizations/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp
export CORE_PEER_ADDRESS=peer0.org1.example.com:7051

peer channel create \
  -o orderer.example.com:7050 \
  --ordererTLSHostnameOverride orderer.example.com \
  --cafile /opt/fabric-samples/test-network/organizations/ordererOrganizations/example.com/tlsca/tlsca.example.com-cert.pem \
  -c $Channel \
  -f /opt/fabric-samples/test-network/channel-artifacts/${Channel}.tx \
  --outputBlock /tmp/${Channel}.block \
  --tls 2>&1

peer channel join -b /tmp/${Channel}.block 2>&1
echo 'Org1 peer joined channel'

# --- Org2 peer join ---
export CORE_PEER_LOCALMSPID=Org2MSP
export CORE_PEER_TLS_ROOTCERT_FILE=/opt/fabric-samples/test-network/organizations/peerOrganizations/org2.example.com/tlsca/tlsca.org2.example.com-cert.pem
export CORE_PEER_MSPCONFIGPATH=/opt/fabric-samples/test-network/organizations/peerOrganizations/org2.example.com/users/Admin@org2.example.com/msp
export CORE_PEER_ADDRESS=peer0.org2.example.com:9051

peer channel join -b /tmp/${Channel}.block 2>&1
echo 'Org2 peer joined channel'
"@

docker run --rm `
    -v "${FabricSamples}:/opt/fabric-samples" `
    --network fabric_test `
    hyperledger/fabric-tools:2.5 `
    bash -c "$Script"

if ($LASTEXITCODE -ne 0) {
    Write-Error "Channel creation failed"
    exit 1
}

Write-Host "=== Channel '$Channel' created and both peers joined ===" -ForegroundColor Green
Write-Host "Next: run deploy-chaincode.ps1"
