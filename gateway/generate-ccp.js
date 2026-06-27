/**
 * generate-ccp.js
 * Reads TLS certificates from the fabric-samples test-network and writes a
 * correct fabric-network v2 connection profile (JSON) for Org1.
 *
 * Run once after the network is up:
 *   node generate-ccp.js
 */
"use strict";
const fs = require("fs");
const path = require("path");

const FABRIC_SAMPLES = path.resolve(
  __dirname,
  "../../fabric-samples/test-network",
);

function readCert(relPath) {
  const fullPath = path.join(FABRIC_SAMPLES, relPath);
  if (!fs.existsSync(fullPath)) {
    throw new Error(
      `Certificate file not found: ${fullPath}\nMake sure the Fabric network is running (start-test-network.sh).`,
    );
  }
  return fs.readFileSync(fullPath, "utf8");
}

const peerTLSCACert = readCert(
  "organizations/peerOrganizations/org1.example.com/tlsca/tlsca.org1.example.com-cert.pem",
);
const ordererTLSCACert = readCert(
  "organizations/ordererOrganizations/example.com/tlsca/tlsca.example.com-cert.pem",
);
const caTLSCert = readCert("organizations/fabric-ca/org1/tls-cert.pem");

const ccp = {
  name: "supply-chain-org1",
  version: "1.0.0",
  client: {
    organization: "Org1",
    connection: {
      timeout: {
        peer: { endorser: "300" },
        orderer: "300",
      },
    },
  },
  channels: {
    mychannel: {
      orderers: ["orderer.example.com"],
      peers: {
        "peer0.org1.example.com": {
          endorsingPeer: true,
          chaincodeQuery: true,
          ledgerQuery: true,
          eventSource: true,
        },
      },
    },
  },
  organizations: {
    Org1: {
      mspid: "Org1MSP",
      peers: ["peer0.org1.example.com"],
      certificateAuthorities: ["ca.org1.example.com"],
    },
  },
  peers: {
    "peer0.org1.example.com": {
      url: "grpcs://localhost:7051",
      tlsCACerts: { pem: peerTLSCACert },
      grpcOptions: {
        "ssl-target-name-override": "peer0.org1.example.com",
        hostnameOverride: "peer0.org1.example.com",
      },
    },
  },
  orderers: {
    "orderer.example.com": {
      url: "grpcs://localhost:7050",
      tlsCACerts: { pem: ordererTLSCACert },
      grpcOptions: {
        "ssl-target-name-override": "orderer.example.com",
        hostnameOverride: "orderer.example.com",
      },
    },
  },
  certificateAuthorities: {
    "ca.org1.example.com": {
      url: "https://localhost:7054",
      caName: "ca-org1",
      tlsCACerts: { pem: [caTLSCert] },
      httpOptions: { verify: false },
    },
  },
};

const OUT = path.join(__dirname, "connection-org1.json");
fs.writeFileSync(OUT, JSON.stringify(ccp, null, 2));
console.log("Connection profile written to:", OUT);
