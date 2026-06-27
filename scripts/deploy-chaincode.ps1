# PowerShell script to deploy chaincode and create channel
$ErrorActionPreference = 'Stop'

$TestNetwork = "D:\BlockChain\fabric-samples\test-network"
$Channel = "mychannel"

Write-Host "=== Deploying chaincode ===" -ForegroundColor Cyan

# Create channel using fabric-tools container
$CreateChannelScript = @"
export FABRIC_CFG_PATH=/opt/fabric-samples/test-network/configtx
export PATH=/opt/fabric-samples/bin:\$PATH
export CORE_PEER_LOCALMSPID=Org1MSP
export CORE_PEER_TLS_ROOTCERT_FILE=/opt/fabric-samples/test-network/organizations/peerOrganizations/org1.example.com/tlsca/tlsca.org1.example.com-cert.pem
export CORE_PEER_MSPCONFIGPATH=/opt/fabric-samples/test-network/organizations/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp
export CORE_PEER_ADDRESS=localhost:7051
peer channel create -o localhost:7050 --ordererTLSCAfile /opt/fabric-samples/test-network/organizations/ordererOrganizations/example.com/tlsca/tlsca.example.com-cert.pem -c $Channel -f /opt/fabric-samples/test-network/channel-artifacts/${Channel}.tx --outputBlock ${Channel}.block
peer channel join -b ${Channel}.block
"@

docker run --rm `
    --name cli `
    -v "//d/BlockChain/fabric-samples:/opt/fabric-samples" `
    -w /opt/fabric-samples/test-network `
    --network fabric_test `
    hyperledger/fabric-tools:2.5 `
    sh -c "$CreateChannelScript"

if ($LASTEXITCODE -ne 0) {
    Write-Error "Channel creation failed"
    exit 1
}

# Deploy chaincode
Write-Host "Deploying chaincode..." -ForegroundColor Yellow
docker run --rm `
    --name cli `
    -v "//d/BlockChain/fabric-samples:/opt/fabric-samples" `
    -v "//d/BlockChain/fabric-supply-chain/chaincode:/opt/chaincode" `
    -w /opt/fabric-samples/test-network `
    --network fabric_test `
    hyperledger/fabric-tools:2.5 `
    sh -c "export PATH=/opt/fabric-samples/bin:\$PATH && ./network.sh deployCC -ccn supplychain -ccp /opt/chaincode -ccl javascript"

Write-Host "=== Chaincode deployed ===" -ForegroundColor Green