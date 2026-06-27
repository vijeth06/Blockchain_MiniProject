#!/usr/bin/env bash
# view-blockchain.sh — View all blockchain data
# Run from WSL: bash /mnt/d/BlockChain/fabric-supply-chain/scripts/view-blockchain.sh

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
peer channel getinfo -c mychannel 2>&1

# ── 2. Committed chaincode ───────────────────────────────────
echo ""
echo "── DEPLOYED CHAINCODE ──────────────────────────────────"
peer lifecycle chaincode querycommitted --channelID mychannel 2>&1

# ── 3. World State — current asset values ───────────────────
echo ""
echo "── WORLD STATE (current ledger values) ─────────────────"
peer chaincode query -C mychannel -n supplychain \
  -c '{"Args":["getAllAssets"]}' 2>&1 | python3 -m json.tool

# ── 4. Asset history ─────────────────────────────────────────
echo ""
echo "── ASSET HISTORY for PROD001 (full audit trail) ────────"
peer chaincode query -C mychannel -n supplychain \
  -c '{"Args":["getAssetHistory","PROD001"]}' 2>&1 | python3 -c "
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
"

# ── 5. Fetch and decode specific blocks ──────────────────────
echo ""
echo "── RAW BLOCK DATA (blocks 6-9 = user transactions) ────"
for BLK in 6 7 8 9; do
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
print(f\"  DataHash  : {hdr['data_hash'][:28]}...\")
print(f\"  PrevHash  : {hdr['previous_hash'][:28]}...\")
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
" 2>/dev/null
done

echo ""
echo "========================================================"
echo "  View complete. Open http://localhost:3000 for the UI."
echo "========================================================"
