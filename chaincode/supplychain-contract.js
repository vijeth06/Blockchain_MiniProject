const { Contract } = require('fabric-contract-api');

const SUPPLY_CHAIN_STAGES = ['Manufacturer', 'Distributor', 'Retailer', 'Customer'];

const VALID_TRANSITIONS = {
  Manufacturer: 'Distributor',
  Distributor: 'Retailer',
  Retailer: 'Customer',
};

function requireNonEmpty(value, fieldName) {
  if (value === undefined || value === null || String(value).trim() === '') {
    throw new Error(`${fieldName} is required`);
  }
  return String(value).trim();
}

function parseAsset(assetString) {
  try {
    return JSON.parse(assetString);
  } catch (error) {
    throw new Error('Stored asset data is corrupted');
  }
}

function getTxTimestamp(ctx) {
  const ts = ctx.stub.getTxTimestamp();
  return new Date(ts.seconds.toNumber() * 1000 + Math.round(ts.nanos / 1e6)).toISOString();
}

class SupplyChainContract extends Contract {
  async Init(ctx) {
    console.log('SupplyChain chaincode initialized');
  }

  async createAsset(ctx, assetId, productName, owner, location, status) {
    const id = requireNonEmpty(assetId, 'assetId');
    const name = requireNonEmpty(productName, 'productName');
    const assetOwner = requireNonEmpty(owner, 'owner');
    const assetLocation = requireNonEmpty(location, 'location');
    const assetStatus = requireNonEmpty(status, 'status');

    if (!SUPPLY_CHAIN_STAGES.includes(assetOwner)) {
      throw new Error(
        `Invalid owner "${assetOwner}". Must be one of: ${SUPPLY_CHAIN_STAGES.join(', ')}`
      );
    }

    if (assetOwner !== 'Manufacturer') {
      throw new Error('New assets must start with owner "Manufacturer"');
    }

    const exists = await this.assetExists(ctx, id);
    if (exists) {
      throw new Error(`Asset ${id} already exists`);
    }

    const asset = {
      assetId: id,
      productName: name,
      owner: assetOwner,
      location: assetLocation,
      status: assetStatus,
      createdAt: getTxTimestamp(ctx),
      updatedAt: getTxTimestamp(ctx),
    };

    await ctx.stub.putState(id, Buffer.from(JSON.stringify(asset)));
    return JSON.stringify(asset);
  }

  async transferAsset(ctx, assetId, newOwner, newLocation, status) {
    const id = requireNonEmpty(assetId, 'assetId');
    const nextOwner = requireNonEmpty(newOwner, 'newOwner');
    const nextLocation = requireNonEmpty(newLocation, 'newLocation');
    const nextStatus = requireNonEmpty(status, 'status');

    if (!SUPPLY_CHAIN_STAGES.includes(nextOwner)) {
      throw new Error(
        `Invalid newOwner "${nextOwner}". Must be one of: ${SUPPLY_CHAIN_STAGES.join(', ')}`
      );
    }

    const assetString = await this.readAsset(ctx, id);
    const asset = parseAsset(assetString);

    const expectedNext = VALID_TRANSITIONS[asset.owner];
    if (!expectedNext) {
      throw new Error(`Asset at "${asset.owner}" cannot be transferred further`);
    }
    if (nextOwner !== expectedNext) {
      throw new Error(
        `Invalid transfer: ${asset.owner} must transfer to ${expectedNext}, not ${nextOwner}`
      );
    }

    asset.owner = nextOwner;
    asset.location = nextLocation;
    asset.status = nextStatus;
    asset.updatedAt = getTxTimestamp(ctx);

    await ctx.stub.putState(id, Buffer.from(JSON.stringify(asset)));
    return JSON.stringify(asset);
  }

  async readAsset(ctx, assetId) {
    const id = requireNonEmpty(assetId, 'assetId');
    const assetBuffer = await ctx.stub.getState(id);
    if (!assetBuffer || assetBuffer.length === 0) {
      throw new Error(`Asset ${id} does not exist`);
    }
    return assetBuffer.toString();
  }

  async getAllAssets(ctx) {
    const iterator = await ctx.stub.getStateByRange('', '');
    const assets = [];

    while (true) {
      const result = await iterator.next();
      if (result.value && result.value.value.toString()) {
        const assetString = result.value.value.toString('utf8');
        try {
          const parsed = JSON.parse(assetString);
          if (parsed.assetId) {
            assets.push(parsed);
          }
        } catch (error) {
          // Skip non-JSON system keys.
        }
      }
      if (result.done) {
        await iterator.close();
        return JSON.stringify(assets);
      }
    }
  }

  async getAssetHistory(ctx, assetId) {
    const id = requireNonEmpty(assetId, 'assetId');
    const exists = await this.assetExists(ctx, id);
    if (!exists) {
      throw new Error(`Asset ${id} does not exist`);
    }

    const iterator = await ctx.stub.getHistoryForKey(id);
    const history = [];

    while (true) {
      const result = await iterator.next();
      if (result.value) {
        history.push({
          txId: result.value.tx_id,
          isDelete: result.value.is_delete,
          timestamp: result.value.timestamp,
          value: result.value.value ? result.value.value.toString('utf8') : null,
        });
      }
      if (result.done) {
        await iterator.close();
        return JSON.stringify(history);
      }
    }
  }

  async assetExists(ctx, assetId) {
    const id = requireNonEmpty(assetId, 'assetId');
    const assetBuffer = await ctx.stub.getState(id);
    return assetBuffer && assetBuffer.length > 0;
  }
}

module.exports = SupplyChainContract;
