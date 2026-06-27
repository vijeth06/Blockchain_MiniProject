#!/bin/bash
echo "=== Testing chaincode in nodeenv ==="
docker rm -f test-chaincode 2>/dev/null || true

echo "1. Testing npm install..."
docker run --rm \
  -v "/mnt/d/BlockChain/fabric-supply-chain/chaincode:/opt/gopath/src/chaincode" \
  -w /opt/gopath/src/chaincode \
  hyperledger/fabric-nodeenv:2.5 \
  sh -c "npm install --production 2>&1 | tail -10"

echo ""
echo "2. Testing fabric-shim can be required..."
docker run --rm \
  -v "/mnt/d/BlockChain/fabric-supply-chain/chaincode:/opt/gopath/src/chaincode" \
  -w /opt/gopath/src/chaincode \
  hyperledger/fabric-nodeenv:2.5 \
  node -e "try { const shim = require('fabric-shim'); const pkg = require('fabric-shim/package.json'); console.log('OK fabric-shim version:', pkg.version); } catch(e) { console.error('ERR:', e.message); process.exit(1); }"

echo ""
echo "3. Testing chaincode loading..."
docker run --rm --name test-chaincode \
  -v "/mnt/d/BlockChain/fabric-supply-chain/chaincode:/opt/gopath/src/chaincode" \
  -w /opt/gopath/src/chaincode \
  -e CORE_CHAINCODE_ID_NAME=supplychain_1.0:51bd9756f3cad1b060643419eb7226bb48cf3162f584c4c09b476a4e979dcb56 \
  hyperledger/fabric-nodeenv:2.5 \
  timeout 5 node index.js 2>&1 || true

echo ""
echo "4. Done"
