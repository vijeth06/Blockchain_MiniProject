#!/usr/bin/env bash
# view-blockchain.sh — View all blockchain data
# Run from WSL: bash /mnt/d/BlockChain/fabric-supply-chain/scripts/view-blockchain.sh

set -euo pipefail

export PATH="/mnt/d/BlockChain/fabric-samples/bin:$PATH"
export FABRIC_CFG_PATH="/mnt/d/BlockChain/fabric-samples/test-network/config"
export CORE_PEER_TLS_ENABLED=true
export CORE_PEER_LOCALMSPID=Org1MSP
export CORE_PEER_TLS_ROOTCERT_FILE="/mnt/d/BlockChain/fabric-samples/test-network/organizations/peerOrganizations/org1.example.com/tlsca/tlsca.org1.example.com-cert.pem"
export CORE_PEER_MSPCONFIGPATH="/mnt/d/BlockChain/fabric-samples/test-network/organizations/peerOrganizations/org1.example.com/users/Admin@org1.example.com/msp"
export CORE_PEER_ADDRESS="localhost:7051"
ORDERER_CA="/mnt/d/BlockChain/fabric-samples/test-network/organizations/ordererOrganizations/example.com/tlsca/tlsca.example.com-cert.pem"

echo "========================================================"
echo "  Hyperledger Fabric — Blockchain Viewer"
echo "========================================================"

# ── 1. Channel info ──────────────────────────────────────────
echo ""
echo "── CHANNEL INFO ────────────────────────────────────────"
peer channel getinfo -c mychannel 2>&1 || echo "  ERROR: Cannot get channel info. Is the network running?"

# ── 2. Committed chaincode ───────────────────────────────────
echo ""
echo "── DEPLOYED CHAINCODE ──────────────────────────────────"
peer lifecycle chaincode querycommitted --channelID mychannel 2>&1 || echo "  ERROR: Cannot query chaincode. Is chaincode deployed?"

# ── 3. World State — current asset values ───────────────────
echo ""
echo "── WORLD STATE (current ledger values) ─────────────────"
ASSETS=$(peer chaincode query -C mychannel -n supplychain \
  -c '{"Args":["getAllAssets"]}' 2>&1) || echo "  No assets found or chaincode not accessible."
if [ ! -z "$ASSETS" ]; then
  echo "$ASSETS" | python3 -m json.tool 2>/dev/null || echo "$ASSETS"
fi

# ── 4. Asset history ─────────────────────────────────────────
echo ""
echo "── ASSET HISTORY for PROD001 (full audit trail) ────────"
HISTORY=$(peer chaincode query -C mychannel -n supplychain \
  -c '{"Args":["getAssetHistory","PROD001"]}' 2>&1) || echo "  No history found (asset may not exist yet)."
if [ ! -z "$HISTORY" ]; then
  echo "$HISTORY" | python3 -c "
import sys, json, base64
data = json.load(sys.stdin)
print(f'  Total entries: {len(data)}')
for i, e in enumerate(data):
    tx  = e.get('txId') or e.get('tx_id','N/A')
    val = e.get('value') or e.get('Value','')
    try:
        obj  = json.loads(base64.b64decode(val)) if val and '==' in val else json.loads(val)
        owner  = obj.get('owner','?')
        status = obj.get('status','?')
        loc    = obj.get('location','?')
    except:
        owner = status = loc = '?'
    print(f'  [{i+1}] TxID: {str(tx)[:32]}...')
    print(f'       Owner: {owner} | Location: {loc} | Status: {status}')
" 2>/dev/null || echo "$HISTORY"
fi

# ── 5. Fetch and decode latest blocks ────────────────────────
echo ""
echo "── LATEST BLOCKS (last 4 committed blocks) ────────────"

# Get the latest block number
LATEST_BLOCK=$(peer channel getinfo -c mychannel 2>/dev/null | grep -oP '(?<=height: )\d+' || echo "0")
if [ "$LATEST_BLOCK" = "0" ] || [ -z "$LATEST_BLOCK" ]; then
  echo "  Cannot determine block height. Is the network running?"
else
  echo "  Current block height: $LATEST_BLOCK"
  
  # Calculate start block (show last 4 blocks, minimum block 1)
  START_BLOCK=$((LATEST_BLOCK > 4 ? LATEST_BLOCK - 3 : 1))
  
  for BLK in $(seq $START_BLOCK $LATEST_BLOCK); do
    peer channel fetch $BLK /tmp/blk${BLK}.pb -c mychannel \
      -o localhost:7050 \
      --ordererTLSHostnameOverride orderer.example.com \
      --cafile "$ORDERER_CA" \
      --tls 2>/dev/null || continue

    echo ""
    echo "  ─── Block #${BLK} ─────────────────────────────────"
    configtxlator proto_decode --input /tmp/blk${BLK}.pb --type common.Block 2>/dev/null | python3 -c "
import sys, json, base64
b = json.load(sys.stdin)
hdr = b['header']
print(f\"  Block     : #{hdr['number']}\")
print(f\"  DataHash  : {hdr.get('data_hash','N/A')[:28]}...\")
print(f\"  PrevHash  : {hdr.get('previous_hash','N/A')[:28]}...\")
txs = b['data']['data']
print(f'  Tx count  : {len(txs)}')
for tx in txs:
    ch = tx.get('payload',{}).get('header',{}).get('channel_header',{})
    msp = tx.get('payload',{}).get('header',{}).get('signature_header',{}).get('creator',{}).get('mspid','?')
    print(f\"  TxID      : {ch.get('tx_id','')[:32]}...\")
    print(f\"  Channel   : {ch.get('channel_id','')}\")
    print(f\"  Signed by : {msp}\")
    acts = tx.get('payload',{}).get('data',{}).get('actions',[])
    for act in acts:
        args_b64 = act.get('payload',{}).get('chaincode_proposal_payload',{}).get('input',{}).get('chaincode_spec',{}).get('input',{}).get('args',[])
        args = [base64.b64decode(a).decode('utf-8','ignore') for a in args_b64]
        if args:
            print(f'  Function  : {args[0]}')
            print(f'  Arguments : {args[1:]}')
" 2>/dev/null || echo "  Could not decode block $BLK"
  done
fi

echo ""
echo "========================================================"
echo "  View complete. Open http://localhost:3000 for the UI."
echo "========================================================"
