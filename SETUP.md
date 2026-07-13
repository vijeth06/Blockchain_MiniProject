# Fabric Supply Chain — Setup & Troubleshooting Guide

## Prerequisites
- Docker Desktop (running, with WSL integration enabled)
- Node.js 18+
- WSL 2 with Ubuntu
- Git

---

## Complete Fresh Start (Clears All Data)

### Step 1: Start the Fabric Network (WSL)
```bash
bash /mnt/d/BlockChain/start-test-network.sh
```

This script will:
1. Stop and remove all existing Fabric containers
2. Clean CA server state
3. Generate all crypto material (certificates, keys, MSP)
4. Start 3 CAs, 1 orderer, 2 peers
5. Create `mychannel` and join both peers
6. Deploy the `supplychain` chaincode
7. Generate `connection-org1.json`
8. Enroll `admin` and `appUser` into the wallet

**Expected output:** `ALL DONE — Network is ready!`

### Step 2: Start the Gateway (PowerShell)
```powershell
cd D:\BlockChain\fabric-supply-chain\gateway
npm start
```

**Expected output:**
```
Gateway listening on http://localhost:3000
Channel: mychannel | Chaincode: supplychain | Identity: appUser
```

### Step 3: Open the Web UI
Open **http://localhost:3000** in your browser.

### Step 4: Create Your First Asset
Use the web UI to create an asset:
```json
{
  "assetId": "PROD001",
  "productName": "Widget",
  "owner": "Manufacturer",
  "location": "Factory",
  "status": "Created"
}
```

### Step 5: View the Blockchain
```bash
bash /mnt/d/BlockChain/fabric-supply-chain/scripts/view-blockchain.sh
```

---

## Common Issues & Solutions

### Issue 1: "Cannot run view-blockchain.sh"
**Cause:** The network is not running or blocks don't exist yet.

**Solution:**
1. Ensure Docker containers are running:
   ```bash
   docker ps
   ```
   You should see: `ca.org1.example.com`, `ca.org2.example.com`, `orderer.example.com`, `peer0.org1.example.com`, `peer0.org2.example.com`

2. If containers are not running, run `start-test-network.sh` again.

### Issue 2: "Gateway cannot start / Connection profile not found"
**Cause:** `connection-org1.json` or wallet is missing.

**Solution:**
```powershell
cd D:\BlockChain\fabric-supply-chain\gateway
npm run setup
```
This runs: `npm install && cd ../chaincode && npm install && cd ../gateway && npm run enroll`

### Issue 3: "Identity not found in wallet"
**Cause:** Wallet was deleted or not enrolled.

**Solution:**
```powershell
cd D:\BlockChain\fabric-supply-chain\gateway
npm run enroll
```

### Issue 4: "No data found" after starting from scratch
**This is expected!** On a fresh start:
- The ledger is empty (no assets)
- You must create assets using the web UI or API
- The `view-blockchain.sh` will show no assets until you create them

### Issue 5: Data cleared after restart
**Cause:** You ran `start-test-network.sh` which does a **full clean** (removes Docker volumes).

**Solution:** 
- If you want to preserve data, do NOT run `start-test-network.sh` again
- Just restart the existing containers:
  ```bash
  docker compose -f /mnt/d/BlockChain/fabric-samples/test-network/compose/compose-test-net.yaml up -d
  ```
- Then restart the gateway: `npm start`

### Issue 6: "Chaincode not found" or "Failed to evaluate transaction"
**Cause:** Chaincode was not deployed or the name is wrong.

**Solution:**
```bash
# Verify chaincode is deployed
peer lifecycle chaincode querycommitted --channelID mychannel

# If not found, redeploy:
bash /mnt/d/BlockChain/redeploy-network.sh
```

### Issue 7: TLS certificate errors
**Cause:** TLS certificates don't match private keys.

**Solution:** The `start-test-network.sh` script automatically fixes TLS issues. If problems persist:
```bash
# Full clean restart
bash /mnt/d/BlockChain/start-test-network.sh
```

---

## File Structure & What's Gitignored

### In Git (shared with team):
- `chaincode/` — Smart contract logic
- `gateway/app.js` — Express API
- `gateway/generate-ccp.js` — Connection profile generator
- `gateway/enrollAdmin.js` — CA enrollment script
- `gateway/registerUser.js` — User registration script
- `client/` — Web UI
- `scripts/` — Helper scripts
- `docs/` — Documentation
- `start-test-network.sh` — Full network startup
- `redeploy-network.sh` — Chaincode redeployment

### NOT in Git (generated at runtime):
- `gateway/wallet/` — Private keys and certificates (SECURITY: never commit)
- `gateway/.env` — Environment configuration
- `gateway/connection-org1.json` — TLS certificates from live network
- `network/crypto/` — All MSP and crypto material

---

## Quick Setup for Team Members

When a team member clones the repo:

1. **Run the full startup script from WSL:**
   ```bash
   bash /mnt/d/BlockChain/start-test-network.sh
   ```

2. **Start the gateway from PowerShell:**
   ```powershell
   cd D:\BlockChain\fabric-supply-chain\gateway
   npm start
   ```

3. **Open http://localhost:3000**

That's it! The startup script handles all crypto generation, network setup, and wallet enrollment.

---

## Verification Checklist

After setup, verify everything works:

1. **Health check:**
   ```bash
   curl http://localhost:3000/health
   ```
   Expected: `{"status":"ok","fabric":"connected",...}`

2. **List assets (should be empty initially):**
   ```bash
   curl http://localhost:3000/assets
   ```
   Expected: `{"ok":true,"data":[]}`

3. **Create a test asset:**
   ```bash
   curl -X POST http://localhost:3000/assets -H "Content-Type: application/json" -d "{\"assetId\":\"TEST001\",\"productName\":\"Test\",\"owner\":\"Manufacturer\",\"location\":\"Factory\",\"status\":\"Created\"}"
   ```

4. **View blockchain:**
   ```bash
   bash /mnt/d/BlockChain/fabric-supply-chain/scripts/view-blockchain.sh
   ```

---

## Architecture Overview

```
User Browser → Web UI (http://localhost:3000)
              ↓
         Express Gateway
              ↓
    Fabric Gateway SDK
              ↓
    ┌─────────┴─────────┐
    ↓                   ↓
Peer0.org1       Peer0.org2
(7051)           (8051)
    ↓                   ↓
    └─────────┬─────────┘
              ↓
         Orderer (7050)
              ↓
         Blocks → Ledger
              ↓
         Chaincode (supplychain)
```

## Block Creation Flow

1. **Proposal:** Client sends transaction proposal to peers
2. **Endorsement:** Peers execute chaincode, simulate transaction, return endorsement
3. **Ordering:** Client sends endorsed transaction to orderer
4. **Block creation:** Orderer batches transactions into blocks (using Raft consensus)
5. **Validation:** Peers validate transactions in the block
6. **Commit:** Block is appended to peer ledgers with `previous_hash` linking to prior block

## How to See Blocks

Run `view-blockchain.sh` to see:
- Channel information
- Deployed chaincode
- Current world state (all assets)
- Asset history (full audit trail)
- Latest blocks with transaction details

Each block shows:
- Block number
- Data hash (SHA256 of block contents)
- Previous hash (links to prior block)
- Transaction count
- Transaction IDs and chaincode function calls

## How Blocks Are Connected

Each block header contains:
- `number`: Sequential block number
- `previous_hash`: SHA256 hash of the previous block's header
- `data_hash`: SHA256 hash of the block's transaction data

This creates an immutable chain: Block N contains the hash of Block N-1. Changing any block would break the hash chain, making tampering detectable.
