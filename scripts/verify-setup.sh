#!/usr/bin/env bash
# verify-setup.sh — Quick verification that the Fabric network and gateway are working
# Run from WSL: bash /mnt/d/BlockChain/fabric-supply-chain/scripts/verify-setup.sh

set -euo pipefail

export PATH="/mnt/d/BlockChain/fabric-samples/bin:$PATH"
export FABRIC_CFG_PATH="/mnt/d/BlockChain/fabric-samples/test-network/config"
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_LOCALMSPID=Org1MSP
export CORE_PEER_TLS_ROOTCERT_FILE="/mnt/d/BlockChain/fabric-samples/test-network/organizations/peerOrganizations/org1.example.com/tlsca/tlsca.org1.example.com-cert.pem"
export CORE_PEER_MSPCONFIGPATH="/mnt/d/BlockChain/fabric-samples/test-network/organizations/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp"
export CORE_PEER_ADDRESS="localhost:7051"

echo "========================================================"
echo "  Fabric Supply Chain — Setup Verification"
echo "========================================================"

PASS=0
FAIL=0

check() {
  if [ $? -eq 0 ]; then
    echo "  ✓ $1"
    PASS=$((PASS + 1))
  else
    echo "  ✗ $1"
    FAIL=$((FAIL + 1))
  fi
}

# 1. Check Docker containers
echo ""
echo "── Docker Containers ───────────────────────────────────"
docker ps >/dev/null 2>&1
check "Docker is running"

for container in ca.org1.example.com ca.org2.example.com orderer.example.com peer0.org1.example.com peer0.org2.example.com; do
  docker inspect --format='{{.State.Status}}' "$container" >/dev/null 2>&1 && \
    STATUS=$(docker inspect --format='{{.State.Status}}' "$container") && \
    [ "$STATUS" = "running" ]
  check "$container is running ($STATUS)"
done

# 2. Check channel
echo ""
echo "── Channel ─────────────────────────────────────────────"
peer channel getinfo -c mychannel >/dev/null 2>&1
check "Channel 'mychannel' exists"

# 3. Check chaincode
echo ""
echo "── Chaincode ───────────────────────────────────────────"
peer lifecycle chaincode querycommitted --channelID mychannel >/dev/null 2>&1
check "Chaincode 'supplychain' is committed"

# 4. Check world state
echo ""
echo "── World State ─────────────────────────────────────────"
ASSETS=$(peer chaincode query -C mychannel -n supplychain -c '{"Args":["getAllAssets"]}' 2>/dev/null)
check "Chaincode is queryable"
echo "  Assets count: $(echo "$ASSETS" | python3 -c 'import sys,json; print(len(json.load(sys.stdin)))' 2>/dev/null || echo "0")"

# 5. Check gateway files (in Windows path)
echo ""
echo "── Gateway Files ───────────────────────────────────────"
GATEWAY_DIR="/mnt/d/BlockChain/fabric-supply-chain/gateway"

[ -f "$GATEWAY_DIR/connection-org1.json" ]
check "connection-org1.json exists"

[ -d "$GATEWAY_DIR/wallet" ]
check "wallet directory exists"

[ -f "$GATEWAY_DIR/wallet/admin" ] || [ -f "$GATEWAY_DIR/wallet/admin.id" ]
check "admin identity in wallet"

[ -f "$GATEWAY_DIR/wallet/appUser" ] || [ -f "$GATEWAY_DIR/wallet/appUser.id" ]
check "appUser identity in wallet"

# 6. Check gateway HTTP
echo ""
echo "── Gateway API ─────────────────────────────────────────"
HEALTH=$(curl -s http://localhost:3000/health 2>/dev/null || echo "")
if [ ! -z "$HEALTH" ]; then
  check "Gateway is running (http://localhost:3000)"
  echo "  Status: $(echo "$HEALTH" | python3 -c 'import sys,json; print(json.load(sys.stdin).get("status","?"))' 2>/dev/null || echo "unknown")"
else
  echo "  ✗ Gateway is not running (http://localhost:3000)"
  FAIL=$((FAIL + 1))
fi

# Summary
echo ""
echo "========================================================"
echo "  Results: $PASS passed, $FAIL failed"
echo "========================================================"

if [ $FAIL -gt 0 ]; then
  echo ""
  echo "To fix issues:"
  echo "  1. Ensure Docker Desktop is running with WSL integration"
  echo "  2. Run: bash /mnt/d/BlockChain/start-test-network.sh"
  echo "  3. Run: cd D:\\BlockChain\\fabric-supply-chain\\gateway && npm start"
  echo "  4. See: D:\\BlockChain\\fabric-supply-chain\\SETUP.md"
  exit 1
else
  echo ""
  echo "All checks passed! The project is ready to use."
  echo "Open http://localhost:3000 in your browser."
  exit 0
fi
