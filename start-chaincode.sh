#!/usr/bin/env bash
# Redeploy the supplychain chaincode to the running test network.
# Run this after any chaincode changes — no need to restart the whole network.
#
# Usage: bash start-chaincode.sh [channel]
#
set -euo pipefail

CHANNEL="${1:-mychannel}"
FABRIC_SAMPLES="/mnt/d/BlockChain/fabric-samples"
CHAINCODE_DIR="/mnt/d/BlockChain/fabric-supply-chain/chaincode"

export PATH="${FABRIC_SAMPLES}/bin:/mnt/d/BlockChain/.wsl-bin:${PATH}"
export CONTAINER_CLI_COMPOSE="docker compose"
export DOCKER_SOCK="/var/run/docker.sock"
export COMPOSE_PROJECT_NAME="docker"

echo "=== Installing npm dependencies in chaincode ==="
(cd "${CHAINCODE_DIR}" && npm install --production 2>&1 | tail -5)

echo "=== Deploying supplychain chaincode to channel: ${CHANNEL} ==="
cd "${FABRIC_SAMPLES}/test-network"
./network.sh deployCC \
  -ccn supplychain \
  -ccp ../../fabric-supply-chain/chaincode \
  -ccl javascript \
  -c "${CHANNEL}"

echo "=== Chaincode deployed successfully ==="
echo "Now start the gateway: cd gateway && npm start"
