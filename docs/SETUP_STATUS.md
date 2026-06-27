# Fabric Supply Chain — Setup Status: ✅ FULLY WORKING

## Verified Working (2026-06-27)

All API endpoints tested and confirmed functional against a live Fabric 2.5 network.

### Test Results

| Test | Result |
|------|--------|
| `GET /health` | `{"status":"ok","fabric":"connected"}` |
| `POST /assets` — Create PROD002 as Manufacturer | `ok: true, owner: Manufacturer` |
| `POST /transfer` — Manufacturer → Distributor | `ok: true, owner: Distributor` |
| `POST /transfer` — Distributor → Retailer | `ok: true, owner: Retailer` |
| `POST /transfer` — Retailer → Customer | `ok: true, owner: Customer` |
| `GET /assets/:id` — Read PROD002 | `ok: true, owner: Customer, status: Delivered` |
| `GET /assets/:id/history` | `ok: true, entries: 4` |
| `GET /assets` — List all | `ok: true, count: 2` |
| `POST /transfer` — Customer → Manufacturer (invalid) | `ok: false, "cannot be transferred further"` |

### Network State
```
Containers: ca_org1, ca_org2, ca_orderer, orderer.example.com, peer0.org1.example.com, peer0.org2.example.com
Channel:    mychannel (Raft consensus)
Chaincode:  supplychain v1.0 Sequence 1 — both orgs approved
Wallet:     admin + appUser enrolled
```

---

## All Issues Fixed

### Code Bugs (Critical)

| # | File | Bug | Fix |
|---|------|-----|-----|
| 1 | `chaincode/index.js` | Wrong `Shim.start()` pattern with re-assigned `Init`/`Invoke` on a Contract instance | Replaced with `module.exports.contracts = [SupplyChainContract]` |
| 2 | `chaincode/package.json` | `start: "node index.js"` — bypasses fabric-chaincode-node bootstrap | Changed to `fabric-chaincode-node start` |
| 3 | `chaincode/package.json` | Missing comma after `start` line — invalid JSON | Added comma |
| 4 | `chaincode/supplychain-contract.js` | `new Date()` non-deterministic across peers → endorsement failures | Replaced with `ctx.stub.getTxTimestamp()` |
| 5 | `gateway/app.js` | `asLocalhost: false` — Docker hostnames don't resolve from host | Changed to `asLocalhost: true` |
| 6 | `gateway/app.js` | `require('dotenv').config()` reads from CWD, not script dir | Changed to explicit `{ path: path.join(__dirname, '.env') }` |
| 7 | `gateway/app.js` | Indentation inconsistency in `connectGateway()` | Fixed |
| 8 | `gateway/registerUser.js` | Hardcoded `enrollmentID: 'user1'` ignoring `IDENTITY` env; no register step | Register-then-enroll with `identityName` |
| 9 | `gateway/enrollAdmin.js` | Used `org1admin:org1adminpw` — user not registered in bootstrap CA | Changed to `admin:adminpw` (CA bootstrap credentials) |
| 10 | `gateway/enrollAdmin.js` | Only handled `tlsCACerts.pem`, crashed with `path` variant | Handles both `pem` and `path` |
| 11 | `gateway/registerUser.js` | Same `pem`/`path` issue | Same fix |
| 12 | `network/connections/connection-org1.json` | Missing `certificateAuthorities` section | Added with correct cert paths |

### Network/Infrastructure Issues

| # | Issue | Fix |
|---|-------|-----|
| 13 | CA TLS cert mismatch — old `tls-cert.pem` referenced deleted private key | `start-test-network.sh` now cleans ALL CA state files before startup |
| 14 | Old Docker volumes had stale ledger state | Script prunes all volumes before restart |
| 15 | Docker Compose reused stopped CA containers (ignoring fresh state) | Script force-removes all containers before `docker compose up` |
| 16 | `registerEnroll.sh` sourced but functions never called | Script now sources AND calls `createOrg1`, `createOrg2`, `createOrderer` |
| 17 | Duplicate keys in peer TLS keystore (enrollment ran twice) | Clean `peerOrganizations/ordererOrganizations` before enrollment |
| 18 | `network.sh createChannel --remove-orphans` killed CA containers | Start CAs separately first, then run `createChannel` |
| 19 | `fabric-samples connection-org1.json` had wrong format (`SampleOrg` MSP, `grpc://`) | Created `generate-ccp.js` that reads live CA certs and writes a correct JSON profile |

### Missing Files (Created)

| File | Purpose |
|------|---------|
| `gateway/.env.example` | Environment variable template |
| `gateway/.env` | Ready-to-use env file |
| `gateway/generate-ccp.js` | Generates `connection-org1.json` from live network TLS certs |
| `gateway/connection-org1.json` | Correct Fabric SDK connection profile (generated at runtime) |
| `scripts/create-channel.ps1` | PowerShell channel creation script |
| `start-test-network.sh` | Complete network startup script (all 8 steps) |

### Cleanup

| Item | Action |
|------|--------|
| `gateway/gateway/` orphaned nested folder | Deleted |
| `chaincode/run-debug.sh` malformed syntax | Rewritten |
| `start-chaincode.sh` broken manual container wiring | Rewritten to use `network.sh deployCC` |

---

## How to Run

```bash
# In WSL — one command does everything
bash /mnt/d/BlockChain/start-test-network.sh

# In PowerShell
cd D:\BlockChain\fabric-supply-chain\gateway
npm start
# → http://localhost:3000
```
