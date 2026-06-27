const assert = require("assert");
const SupplyChainContract = require("../supplychain-contract");

function createMockStub() {
  const state = {};
  return {
    putState: async (key, value) => {
      state[key] = value;
    },
    getState: async (key) => state[key] || null,
    getStateByRange: async () => ({
      next: async () => ({ done: true, value: null }),
      close: async () => {},
    }),
    getHistoryForKey: async () => ({
      next: async () => ({ done: true, value: null }),
      close: async () => {},
    }),
    getTxTimestamp: () => ({
      seconds: { toNumber: () => Math.floor(Date.now() / 1000) },
      nanos: 0,
    }),
  };
}

function createMockContext() {
  return { stub: createMockStub() };
}

describe("SupplyChainContract", () => {
  const contract = new SupplyChainContract();
  let ctx;

  beforeEach(() => {
    ctx = createMockContext();
  });

  describe("createAsset", () => {
    it("should create asset with Manufacturer", async () => {
      const result = await contract.createAsset(
        ctx,
        "PROD001",
        "Widget",
        "Manufacturer",
        "Factory",
        "Created",
      );
      const asset = JSON.parse(result);
      assert.strictEqual(asset.assetId, "PROD001");
      assert.strictEqual(asset.owner, "Manufacturer");
    });

    it("should reject non-Manufacturer owner", async () => {
      await assert.rejects(
        contract.createAsset(
          ctx,
          "PROD002",
          "Widget",
          "Distributor",
          "Warehouse",
          "Created",
        ),
        /New assets must start with owner "Manufacturer"/,
      );
    });

    it("should reject invalid owner", async () => {
      await assert.rejects(
        contract.createAsset(
          ctx,
          "PROD003",
          "Widget",
          "Invalid",
          "Factory",
          "Created",
        ),
        /Invalid owner/,
      );
    });

    it("should reject duplicate assetId", async () => {
      await contract.createAsset(
        ctx,
        "PROD001",
        "Widget",
        "Manufacturer",
        "Factory",
        "Created",
      );
      await assert.rejects(
        contract.createAsset(
          ctx,
          "PROD001",
          "Widget2",
          "Manufacturer",
          "Factory",
          "Created",
        ),
        /already exists/,
      );
    });
  });

  describe("transferAsset", () => {
    beforeEach(async () => {
      await contract.createAsset(
        ctx,
        "PROD001",
        "Widget",
        "Manufacturer",
        "Factory",
        "Created",
      );
    });

    it("should transfer Manufacturer to Distributor", async () => {
      const result = await contract.transferAsset(
        ctx,
        "PROD001",
        "Distributor",
        "Warehouse",
        "In Transit",
      );
      const asset = JSON.parse(result);
      assert.strictEqual(asset.owner, "Distributor");
      assert.strictEqual(asset.location, "Warehouse");
    });

    it("should reject invalid transfer path", async () => {
      await assert.rejects(
        contract.transferAsset(
          ctx,
          "PROD001",
          "Retailer",
          "Store",
          "In Transit",
        ),
        /Invalid transfer/,
      );
    });

    it("should reject transfer to Customer from Manufacturer", async () => {
      await assert.rejects(
        contract.transferAsset(ctx, "PROD001", "Customer", "Home", "Delivered"),
        /Invalid transfer/,
      );
    });
  });
});
