# Next Steps

## Development

### Run Locally
```bash
# Start Fabric network (WSL)
wsl bash /mnt/d/BlockChain/start-test-network.sh

# Install dependencies (PowerShell)
cd fabric-supply-chain/gateway
npm install
cd ../chaincode
npm install

# Enroll identities
cd ../gateway
npm run enroll

# Start gateway
npm start
```

### Test Flow
1. Open http://localhost:3000
2. Create asset: PROD001, Manufacturer, Factory
3. Transfer to Distributor, Warehouse
4. Transfer to Retailer, Store
5. Transfer to Customer, Delivered
6. Check history tab for full trail

## Production Deployment

### Environment Variables
- `PORT` - Gateway port (default: 3000)
- `CONNECTION_PROFILE` - Path to Fabric connection JSON
- `WALLET_PATH` - Path to wallet storage
- `IDENTITY` - User identity name (default: appUser)
- `CHANNEL_NAME` - Fabric channel (default: mychannel)
- `CHAINCODE_NAME` - Chaincode name (default: supplychain)

### Docker Deployment
Build and run gateway container with environment variables passed via env file.

### Security Checklist
- [ ] Enable TLS verification (`verify: true`)
- [ ] Configure CORS origins
- [ ] Set rate limiting
- [ ] Use HTTPS reverse proxy
- [ ] Store wallet securely (not in repo)

### Monitoring
- Log Fabric transaction responses
- Track gateway metrics
- Monitor wallet identity expiry