const FabricCAServices = require("fabric-ca-client");
const { Wallets } = require("fabric-network");
const fs = require("fs");
const path = require("path");
require("dotenv").config({ path: path.join(__dirname, ".env") });

function resolveConnectionProfile() {
  const ccpPath = process.env.CONNECTION_PROFILE;
  if (!ccpPath) {
    throw new Error("CONNECTION_PROFILE environment variable is not set");
  }
  const resolved = path.isAbsolute(ccpPath)
    ? ccpPath
    : path.resolve(__dirname, ccpPath);
  if (!fs.existsSync(resolved)) {
    throw new Error(`Connection profile not found: ${resolved}`);
  }
  return {
    ccp: JSON.parse(fs.readFileSync(resolved, "utf8")),
    ccpDir: path.dirname(resolved),
  };
}

async function main() {
  try {
    const { ccp, ccpDir } = resolveConnectionProfile();
    const caName = Object.keys(ccp.certificateAuthorities)[0];
    const caInfo = ccp.certificateAuthorities[caName];

    let caTLSCACerts;
    if (caInfo.tlsCACerts && caInfo.tlsCACerts.pem) {
      caTLSCACerts = Array.isArray(caInfo.tlsCACerts.pem)
        ? caInfo.tlsCACerts.pem[0]
        : caInfo.tlsCACerts.pem;
    } else if (caInfo.tlsCACerts && caInfo.tlsCACerts.path) {
      const certPath = path.isAbsolute(caInfo.tlsCACerts.path)
        ? caInfo.tlsCACerts.path
        : path.resolve(ccpDir, caInfo.tlsCACerts.path);
      caTLSCACerts = fs.readFileSync(certPath, "utf8");
    }

    const caClient = new FabricCAServices(
      caInfo.url,
      { trustedRoots: caTLSCACerts, verify: false },
      caInfo.caName,
    );

    const walletPath = path.resolve(
      __dirname,
      process.env.WALLET_PATH || "wallet",
    );
    const wallet = await Wallets.newFileSystemWallet(walletPath);
    console.log(`Wallet path: ${walletPath}`);

    const identityName = process.env.IDENTITY || "appUser";
    const userIdentity = await wallet.get(identityName);
    if (userIdentity) {
      console.log(
        `An identity for the user "${identityName}" already exists in the wallet`,
      );
      return;
    }

    const adminIdentity = await wallet.get("admin");
    if (!adminIdentity) {
      console.log(
        "Admin identity not found in wallet. Run npm run enroll:admin first.",
      );
      process.exit(1);
    }

    const provider = wallet
      .getProviderRegistry()
      .getProvider(adminIdentity.type);
    const adminUser = await provider.getUserContext(adminIdentity, "admin");

    // Register the user with the CA, then enroll to get the certificate
    let secret;
    try {
      secret = await caClient.register(
        {
          affiliation: "org1.department1",
          enrollmentID: identityName,
          role: "client",
        },
        adminUser,
      );
      console.log(`Successfully registered user "${identityName}" with CA`);
    } catch (regError) {
      if (
        regError.message &&
        regError.message.toLowerCase().includes("already registered")
      ) {
        console.log(
          `User "${identityName}" already registered with CA — proceeding to enroll`,
        );
        // Fall back to the pre-registered user1 credentials from the test network
        secret = identityName === "appUser" ? "user1pw" : identityName + "pw";
      } else {
        throw regError;
      }
    }

    const enrollment = await caClient.enroll({
      enrollmentID: identityName,
      enrollmentSecret: secret,
    });

    const x509Identity = {
      credentials: {
        certificate: enrollment.certificate,
        privateKey: enrollment.key.toBytes(),
      },
      mspId: "Org1MSP",
      type: "X.509",
    };
    await wallet.put(identityName, x509Identity);
    console.log(
      `Successfully enrolled user "${identityName}" and imported it into the wallet`,
    );
  } catch (error) {
    console.error(`Failed to enroll user: ${error.message}`);
    process.exit(1);
  }
}

main();
