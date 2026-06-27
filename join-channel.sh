#!/bin/bash
set -ex
export PATH="/mnt/d/BlockChain/.wsl-bin:/mnt/d/BlockChain/fabric-samples/bin:$PATH"
cd /mnt/d/BlockChain/fabric-samples/test-network
. scripts/envVar.sh

export FABRIC_CFG_PATH=${PWD}/config

# Wait for peers to be ready
echo "Waiting for peers to be ready..."
for i in $(seq 1 30); do
  if peer node status 2>/dev/null | grep -q "peer0.org1"; then
    echo "Peer ready after ${i}0 seconds"
    break
  fi
  sleep 5
done

# Create or verify channel exists
echo "Checking channel..."
peer channel list 2>&1 || true

# Join peer0.org1
echo "Joining peer0.org1..."
setGlobals 1
peer channel join -b ./channel-artifacts/mychannel.block 2>&1

# Join peer0.org2
echo "Joining peer0.org2..."
setGlobals 2
peer channel join -b ./channel-artifacts/mychannel.block 2>&1

echo "=== Join complete ==="
setGlobals 1
peer channel list 2>&1
