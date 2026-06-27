#!/bin/bash
set -e
export PATH="/mnt/d/BlockChain/.wsl-bin:/mnt/d/BlockChain/fabric-samples/bin:$PATH"
cd /mnt/d/BlockChain/fabric-samples/test-network

PEER0_ORG2_CFG="${PWD}/organizations/peerOrganizations/org2.example.com/peers/peer0.org2.example.com"
export FABRIC_CFG_PATH="${PWD}/../config"
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_LOCALMSPID=Org2MSP
export CORE_PEER_TLS_ROOTCERT_FILE="${PWD}/organizations/peerOrganizations/org2.example.com/tlsca/tlsca.org2.example.com-cert.pem"
export CORE_PEER_MSPCONFIGPATH="${PWD}/organizations/peerOrganizations/org2.example.com/users/Admin@org2.example.com/msp"
export CORE_PEER_ADDRESS=localhost:9051

echo "Joining peer0.org2 to mychannel..."
peer channel join -b ./channel-artifacts/mychannel.block 2>&1 && echo "SUCCESS: peer0.org2 joined mychannel"