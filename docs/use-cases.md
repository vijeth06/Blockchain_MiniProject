# Use Cases

## Supply Chain Tracking

### 1. Create Product
- Manufacturer creates new product on ledger
- Initial owner must be "Manufacturer"
- All fields required: assetId, productName, owner, location, status

### 2. Transfer Product
- Products move through defined stages: Manufacturer → Distributor → Retailer → Customer
- Each transfer requires: assetId, newOwner, newLocation, status
- Invalid transfers are rejected by chaincode validation

### 3. Query Product
- Read current state of any asset by ID
- Get full transaction history for audit trail
- List all assets on the channel

### 4. Verify Authenticity
- Immutable ledger provides tamper-proof record
- Full history shows complete ownership chain
- Timestamped transactions prove product journey

### 5. Web Interface
- Create assets through form UI
- Transfer assets between parties
- View asset details and history
- Monitor Fabric connection status