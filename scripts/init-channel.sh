#!/bin/sh
export FABRIC_CFG_PATH=/opt/fabric-samples/test-network/configtx
export PATH=/opt/fabric-samples/bin:$PATH

cd /opt/fabric-samples/test-network

# Create channel
peer channel create -o localhost:7050 --ordererTLSCAfile /opt/fabric-samples/test-network/organizations/ordererOrganizations/example.com/tlsca/tlsca.example.com-cert.pem -c mychannel -f /opt/fabric-samples/test-network/channel-artifacts/mychannel.tx --outputBlock mychannel.block

# Join org1 peer
CORE_PEER_LOCALMSPID=Org1MSP
CORE_PEER_TLS_ROOTCERT_FILE=/opt/fabric-samples/test-network/organizations/peerOrganizations/org1.example.com/tlsca/tlsca.org1.example.com-cert.pem
CORE_PEER_MSPCONFIGPATH=/opt/fabric-samples/test-network/organizations/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp
CORE_PEER_ADDRESS=localhost:7051

peer channel join -b mychannel.block