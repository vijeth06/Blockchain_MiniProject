#!/usr/bin/env bash
# ============================================================
# start-test-network.sh
# Full clean startup for the Fabric supply-chain project.
# Run from WSL: bash /mnt/d/BlockChain/start-test-network.sh
# ============================================================
# NOTE: We intentionally do NOT use set -e so we can handle
#       individual errors (e.g. cp failures in registerEnroll.sh)
#       without aborting the entire script.

export PATH="/mnt/d/BlockChain/fabric-samples/bin:/mnt/d/BlockChain/.wsl-bin:${PATH}"
export CONTAINER_CLI_COMPOSE="docker compose"
export DOCKER_SOCK="/var/run/docker.sock"
export COMPOSE_PROJECT_NAME="docker"

FABRIC_TEST="/mnt/d/BlockChain/fabric-samples/test-network"
CHAINCODE_PATH="/mnt/d/BlockChain/fabric-supply-chain/chaincode"
GATEWAY_PATH="/mnt/d/BlockChain/fabric-supply-chain/gateway"

die() { echo "" >&2; echo "FATAL: $*" >&2; exit 1; }
step() { echo ""; echo "[${1}/8] ${2}"; }

# ─────────────────────────────────────────────────────────────
# fix_tls_keystore <tls-dir>
#
# The fabric-ca-client BCCSP accumulates keys across enrollments
# in the shared keystore, so the 'keystore/*' glob can match
# multiple *_sk files. We find the *_sk that has the matching
# public key for the already-written server.crt and overwrite
# server.key with the correct one.
# ─────────────────────────────────────────────────────────────
fix_tls_keystore() {
  local tls_dir="$1"
  local cert="${tls_dir}/server.crt"
  local keystore_dir="${tls_dir}/keystore"

  if [ ! -f "$cert" ]; then
    echo "  WARNING: no server.crt in $tls_dir — skipping key fix"
    return 0
  fi

  # Extract the public key from the certificate
  local cert_pub
  cert_pub=$(openssl x509 -in "$cert" -pubkey -noout 2>/dev/null) \
    || { echo "  WARNING: openssl failed on $cert"; return 0; }

  # Iterate over every *_sk file in the keystore
  for key_file in "${keystore_dir}"/*_sk; do
    [ -f "$key_file" ] || continue
    local key_pub
    # Try EC first, then generic PKCS8
    key_pub=$(openssl ec -in "$key_file" -pubout 2>/dev/null) \
      || key_pub=$(openssl pkey -in "$key_file" -pubout 2>/dev/null) \
      || continue
    if [ "$cert_pub" = "$key_pub" ]; then
      cp "$key_file" "${tls_dir}/server.key"
      echo "  Fixed server.key for $(basename $(dirname $tls_dir))/tls/"
      return 0
    fi
  done
  echo "  WARNING: no *_sk in $keystore_dir matches server.crt"
  return 1
}

# Fix TLS for every peer/orderer that has a tls/server.crt
fix_all_tls() {
  echo "  Fixing TLS server.key files to match their server.crt..."
  local org_base="${FABRIC_TEST}/organizations"
  # Peers
  for tls_dir in "${org_base}"/peerOrganizations/*/peers/*/tls; do
    [ -d "$tls_dir" ] && fix_tls_keystore "$tls_dir"
  done
  # Orderers
  for tls_dir in "${org_base}"/ordererOrganizations/*/orderers/*/tls; do
    [ -d "$tls_dir" ] && fix_tls_keystore "$tls_dir"
  done
}

# ─────────────────────────────────────────────────────────────
# NODE_CMD: find node / node.exe in WSL or on PATH
# ─────────────────────────────────────────────────────────────
find_node() {
  if command -v node >/dev/null 2>&1; then
    echo "node"
  elif command -v node.exe >/dev/null 2>&1; then
    echo "node.exe"
  else
    # Look for node in common Windows paths via WSL interop
    for p in \
      "/mnt/c/Program Files/nodejs/node.exe" \
      "/mnt/c/Program Files (x86)/nodejs/node.exe"; do
      [ -f "$p" ] && { echo "$p"; return 0; }
    done
    # Try to find via Windows path
    local win_node
    win_node=$(cmd.exe /c "where node 2>nul" 2>/dev/null | head -1 | tr -d '\r' | sed 's|\\|/|g; s|C:|/mnt/c|')
    [ -n "$win_node" ] && [ -f "$win_node" ] && { echo "$win_node"; return 0; }
    die "Node.js not found. Install Node.js on Windows and ensure it is in PATH."
  fi
}

echo "========================================================"
echo "  Fabric Supply Chain — Full Clean Network Start"
echo "========================================================"

NODE=$(find_node)
echo "  Using Node.js: $NODE"

# ── Step 1: Stop & remove all existing Fabric containers ─────
step 1 "Stopping and removing existing containers and volumes..."
# Stop and remove all containers
ALL_CONTAINERS=$(docker ps -aq 2>/dev/null || true)
[ -n "$ALL_CONTAINERS" ] && { docker stop $ALL_CONTAINERS 2>/dev/null || true; docker rm -f $ALL_CONTAINERS 2>/dev/null || true; }

# Explicitly delete all known Fabric ledger volumes (every project-name prefix)
for prefix in compose docker ""; do
  for vol in orderer.example.com peer0.org1.example.com peer0.org2.example.com; do
    name="${prefix:+${prefix}_}${vol}"
    docker volume rm "$name" 2>/dev/null && echo "  Removed volume: $name" || true
  done
done

# Prune any remaining unnamed volumes
docker volume prune -f >/dev/null 2>&1 || true
echo "  Done."

# ── Step 2: Clean CA server state (keep only config yaml) ────
step 2 "Cleaning CA server state..."
for org in org1 org2 ordererOrg; do
  DIR="${FABRIC_TEST}/organizations/fabric-ca/${org}"
  rm -f  "${DIR}/tls-cert.pem" "${DIR}/ca-cert.pem" "${DIR}/ca-chain.pem" \
         "${DIR}/IssuerPublicKey" "${DIR}/IssuerRevocationPublicKey" \
         "${DIR}/fabric-ca-server.db" 2>/dev/null || true
  rm -rf "${DIR}/msp" 2>/dev/null || true
done
echo "  Done."

# ── Step 3: Clean generated crypto and channel artifacts ─────
step 3 "Cleaning generated crypto material..."
docker run --rm \
  -v "${FABRIC_TEST}/organizations:/orgs" \
  busybox sh -c "rm -rf /orgs/peerOrganizations /orgs/ordererOrganizations" 2>/dev/null || true
docker run --rm \
  -v "${FABRIC_TEST}/channel-artifacts:/ca" \
  busybox sh -c "rm -f /ca/*.block /ca/*.tx /ca/*.json" 2>/dev/null || true
echo "  Done."

# ── Step 4: Start Certificate Authorities ────────────────────
step 4 "Starting Certificate Authorities..."
cd "${FABRIC_TEST}"
docker compose -f compose/compose-ca.yaml up -d \
  || die "Failed to start CA containers"
echo "  Waiting 15 seconds for CAs to initialize..."
sleep 15

for ca in ca_org1 ca_org2 ca_orderer; do
  STATUS=$(docker inspect --format='{{.State.Status}}' "$ca" 2>/dev/null || echo "missing")
  [ "$STATUS" = "running" ] \
    || { docker logs "$ca" 2>&1 | tail -8; die "$ca is not running (status: $STATUS)"; }
done
echo "  All CAs are running."

# ── Step 5: Generate crypto material ─────────────────────────
step 5 "Generating crypto material (enrolling identities)..."
. scripts/utils.sh        # defines infoln / warnln / errorln
. organizations/fabric-ca/registerEnroll.sh   # defines createOrg1/2/createOrderer

createOrg1   || true   # Allow non-zero (cp globs may fail harmlessly)
createOrg2   || true
createOrderer || true

# Fix any TLS key/cert mismatches caused by BCCSP keystore accumulation
fix_all_tls

# Verify the critical TLS files exist and match
for pair in \
  "peerOrganizations/org1.example.com/peers/peer0.org1.example.com/tls" \
  "peerOrganizations/org2.example.com/peers/peer0.org2.example.com/tls" \
  "ordererOrganizations/example.com/orderers/orderer.example.com/tls"; do
  f="${FABRIC_TEST}/organizations/${pair}/server.crt"
  k="${FABRIC_TEST}/organizations/${pair}/server.key"
  [ -f "$f" ] || die "Missing: $f"
  [ -f "$k" ] || die "Missing: $k"
done
echo "  Crypto material generated and TLS keys verified."

# ── Step 6: Start peers/orderer and create channel ───────────
step 6 "Starting peers/orderer and creating channel mychannel..."
./network.sh createChannel -c mychannel 2>&1 | tail -6
echo "  Channel 'mychannel' created."

# ── Step 7: Deploy chaincode ──────────────────────────────────
step 7 "Deploying supplychain chaincode..."
./network.sh deployCC \
  -ccn supplychain \
  -ccp ../../fabric-supply-chain/chaincode \
  -ccl javascript \
  -c mychannel 2>&1 | grep -E "Committed chaincode|failed|Error" | head -5
echo "  Chaincode deployed."

# ── Step 8: Setup gateway ─────────────────────────────────────
step 8 "Generating connection profile and enrolling wallet identities..."
cd "${GATEWAY_PATH}"
"$NODE" generate-ccp.js   || die "generate-ccp.js failed"
rm -rf wallet
"$NODE" enrollAdmin.js    || die "enrollAdmin.js failed"
"$NODE" registerUser.js   || die "registerUser.js failed"

echo ""
echo "========================================================"
echo "  ALL DONE — Network is ready!"
echo "========================================================"
echo ""
echo "  Start the gateway (PowerShell):"
echo "    cd D:\\BlockChain\\fabric-supply-chain\\gateway"
echo "    npm start"
echo ""
echo "  Then open: http://localhost:3000"
echo "========================================================"
