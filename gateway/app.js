require("dotenv").config({ path: require("path").join(__dirname, ".env") });
const express = require("express");
const fs = require("fs");
const path = require("path");
const { Gateway, Wallets } = require("fabric-network");
const helmet = require("helmet");
const cors = require("cors");

const app = express();
app.use(helmet());
app.use(cors({ origin: true, credentials: true }));
app.use(express.json({ limit: "1mb" }));
app.use(express.static(path.join(__dirname, "..", "client")));

const CHANNEL_NAME = process.env.CHANNEL_NAME || "mychannel";
const CHAINCODE_NAME = process.env.CHAINCODE_NAME || "supplychain";
const IDENTITY = process.env.IDENTITY || "appUser";
const WALLET_PATH = path.resolve(
  __dirname,
  process.env.WALLET_PATH || "wallet",
);

function resolveConnectionProfile() {
  const ccpPath = process.env.CONNECTION_PROFILE;
  if (!ccpPath) {
    throw new Error("CONNECTION_PROFILE is required");
  }
  const resolved = path.isAbsolute(ccpPath)
    ? ccpPath
    : path.resolve(__dirname, ccpPath);
  if (!fs.existsSync(resolved)) {
    throw new Error(`Connection profile not found: ${resolved}`);
  }
  return JSON.parse(fs.readFileSync(resolved, "utf8"));
}

function requireFields(body, fields) {
  const missing = fields.filter(
    (field) => !body[field] || String(body[field]).trim() === "",
  );
  if (missing.length > 0) {
    const error = new Error(`Missing required fields: ${missing.join(", ")}`);
    error.status = 400;
    throw error;
  }
}

async function connectGateway() {
  const ccp = resolveConnectionProfile();
  const wallet = await Wallets.newFileSystemWallet(WALLET_PATH);
  const userIdentity = await wallet.get(IDENTITY);
  if (!userIdentity) {
    const error = new Error(
      `Identity "${IDENTITY}" not found in wallet. Run: npm run enroll`,
    );
    error.status = 503;
    throw error;
  }

  const gateway = new Gateway();
  await gateway.connect(ccp, {
    wallet,
    identity: IDENTITY,
    discovery: { enabled: true, asLocalhost: true },
  });
  return gateway;
}

async function withContract(handler) {
  let gateway;
  try {
    gateway = await connectGateway();
    const network = await gateway.getNetwork(CHANNEL_NAME);
    const contract = network.getContract(CHAINCODE_NAME);
    return await handler(contract);
  } finally {
    if (gateway) {
      gateway.disconnect();
    }
  }
}

function handleError(res, error) {
  const status = error.status || 500;
  res.status(status).json({ ok: false, error: error.message });
}

app.get("/health", async (req, res) => {
  try {
    resolveConnectionProfile();
    const wallet = await Wallets.newFileSystemWallet(WALLET_PATH);
    const userIdentity = await wallet.get(IDENTITY);
    if (!userIdentity) {
      return res.status(503).json({
        status: "degraded",
        fabric: "wallet missing identity — run npm run enroll",
        channel: CHANNEL_NAME,
        chaincode: CHAINCODE_NAME,
      });
    }

    await withContract(async (contract) => {
      await contract.evaluateTransaction("getAllAssets");
    });

    res.json({
      status: "ok",
      fabric: "connected",
      channel: CHANNEL_NAME,
      chaincode: CHAINCODE_NAME,
      identity: IDENTITY,
    });
  } catch (error) {
    res.status(503).json({
      status: "degraded",
      fabric: "unreachable",
      error: error.message,
      hint: "Start Docker and run start-test-network.sh, then npm run enroll",
    });
  }
});

app.get("/assets", async (req, res) => {
  try {
    const result = await withContract((contract) =>
      contract.evaluateTransaction("getAllAssets"),
    );
    res.json({ ok: true, data: JSON.parse(result.toString()) });
  } catch (error) {
    handleError(res, error);
  }
});

app.post("/assets", async (req, res) => {
  try {
    requireFields(req.body, [
      "assetId",
      "productName",
      "owner",
      "location",
      "status",
    ]);
    const { assetId, productName, owner, location, status } = req.body;
    const result = await withContract((contract) =>
      contract.submitTransaction(
        "createAsset",
        assetId,
        productName,
        owner,
        location,
        status,
      ),
    );
    res.status(201).json({ ok: true, data: JSON.parse(result.toString()) });
  } catch (error) {
    handleError(res, error);
  }
});

app.post("/transfer", async (req, res) => {
  try {
    requireFields(req.body, ["assetId", "newOwner", "newLocation", "status"]);
    const { assetId, newOwner, newLocation, status } = req.body;
    const result = await withContract((contract) =>
      contract.submitTransaction(
        "transferAsset",
        assetId,
        newOwner,
        newLocation,
        status,
      ),
    );
    res.json({ ok: true, data: JSON.parse(result.toString()) });
  } catch (error) {
    handleError(res, error);
  }
});

app.get("/assets/:assetId/history", async (req, res) => {
  try {
    if (!req.params.assetId || req.params.assetId.trim() === "") {
      const error = new Error("assetId is required");
      error.status = 400;
      throw error;
    }
    const result = await withContract((contract) =>
      contract.evaluateTransaction("getAssetHistory", req.params.assetId),
    );
    res.json({ ok: true, data: JSON.parse(result.toString()) });
  } catch (error) {
    handleError(res, error);
  }
});

app.get("/assets/:assetId", async (req, res) => {
  try {
    if (!req.params.assetId || req.params.assetId.trim() === "") {
      const error = new Error("assetId is required");
      error.status = 400;
      throw error;
    }
    const result = await withContract((contract) =>
      contract.evaluateTransaction("readAsset", req.params.assetId),
    );
    res.json({ ok: true, data: JSON.parse(result.toString()) });
  } catch (error) {
    handleError(res, error);
  }
});

const port = process.env.PORT || 3000;
const server = app.listen(port, () => {
  console.log(`Gateway listening on http://localhost:${port}`);
  console.log(
    `Channel: ${CHANNEL_NAME} | Chaincode: ${CHAINCODE_NAME} | Identity: ${IDENTITY}`,
  );
});

process.on("SIGTERM", () => {
  console.log("SIGTERM received, shutting down gracefully");
  server.close(() => {
    console.log("Server closed");
    process.exit(0);
  });
});

process.on("SIGINT", () => {
  console.log("SIGINT received, shutting down gracefully");
  server.close(() => {
    console.log("Server closed");
    process.exit(0);
  });
});
