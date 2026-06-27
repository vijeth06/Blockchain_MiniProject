# Folder Structure

```text
fabric-supply-chain/
├── README.md
├── docs/
│   ├── architecture.md
│   ├── folder-structure.md
│   ├── setup.md
│   ├── use-cases.md
│   └── next-steps.md
├── chaincode/
│   ├── supplychain-contract.js
│   ├── index.js
│   └── test/
│       └── supplychain-contract.test.js
├── gateway/
│   ├── app.js
│   ├── enrollAdmin.js
│   ├── registerUser.js
│   └── package.json
├── client/
│   ├── index.html
│   ├── app.js
│   └── style.css
└── network/
    └── connections/
        └── connection-org1.json
```

## Why each folder exists
- chaincode: smart contract logic for supply chain records.
- gateway: client service that talks to Fabric.
- client: web pages for users.
- network: connection profiles and Fabric network files.
- docs: project explanation and diagrams.
