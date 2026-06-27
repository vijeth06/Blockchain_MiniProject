#!/usr/bin/env bash
# ============================================================
# redeploy-network.sh
# Redeploy the supplychain chaincode to the RUNNING network.
# Use this after making chaincode changes — no full restart.
# Run from WSL: bash /mnt/d/BlockChain/redeploy-network.sh [sequence]
# ============================================================
set -euo pipefail

export PATH="/mnt/d/BlockChain/fabric-samples/bin:/mnt/d/BlockChain/.wsl-bin:${PATH}"
export CONTAINER_CLI_COMPOSE="docker compose"
export DOCKER_SOCK="/var/run/docker.sock"
export COMPOSE_PROJECT_NAME="docker"

SEQUENCE="${1:-auto}"
FABRIC_TEST="/mnt/d/BlockChain/fabric-samples/test-network"
CHAINCODE_PATH="/mnt/d/BlockChain/fabric-supply-chain/chaincode"

echo "=== Installing chaincode npm dependencies ==="
(cd "${CHAINCODE_PATH}" && npm install --production 2>&1 | tail -3)

echo "=== Deploying chaincode (sequence: ${SEQUENCE}) ==="
cd "${FABRIC_TEST}"
./network.sh deployCC \
  -ccn supplychain \
  -ccp ../../fabric-supply-chain/chaincode \
  -ccl javascript \
  -c mychannel \
  -ccs "${SEQUENCE}" 2>&1 | grep -E "Committed|Error|failed" | head -5

echo "=== Chaincode redeployed successfully ==="
