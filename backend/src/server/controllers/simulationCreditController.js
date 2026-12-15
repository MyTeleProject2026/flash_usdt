import crypto from "node:crypto";
import TronWeb from "tronweb";
import { query } from "../config/dbconnection.js";

const tronWeb = new TronWeb({ fullHost: process.env.TRON_FULL_HOST || "https://api.trongrid.io" });
const SIMULATION_TTL_HOURS = 24;

function validAmount(value) {
  if (typeof value !== "string" && typeof value !== "number") return false;
  const text = String(value).trim();
  return /^(?:0|[1-9]\d{0,11})(?:\.\d{1,6})?$/.test(text) && Number(text) > 0;
}

function publicCredit(credit, claimCode) {
  const createdAt = new Date(credit.created_at);
  const expiresAt = new Date(createdAt.getTime() + SIMULATION_TTL_HOURS * 60 * 60 * 1000);
  const expired = Date.now() >= expiresAt.getTime();
  return {
    id: credit.id,
    address: credit.address,
    amount: credit.amount,
    asset: "FUSDT-SIM",
    displaySymbol: "FUSDT (SIMULATION ONLY)",
    network: "TRON_MAINNET_SIMULATION",
    status: expired ? "EXPIRED SIMULATION — NOT ON-CHAIN" : "SIMULATED — NOT ON-CHAIN USDT",
    spendable: false,
    isOnChain: false,
    expiresAt: expiresAt.toISOString(),
    ...(claimCode ? { claimCode } : {}),
    createdAt: createdAt.toISOString(),
    note: credit.note || ""
  };
}

export async function createSimulationCredit(req, res) {
  try {
    const { address, amount, note = "" } = req.body || {};
    if (typeof address !== "string" || !tronWeb.isAddress(address)) {
      return res.status(400).json({ message: "A valid TRON recipient address is required." });
    }
    if (!validAmount(amount)) {
      return res.status(400).json({ message: "Amount must be positive and have no more than 6 decimal places." });
    }
    if (typeof note !== "string" || note.length > 240) {
      return res.status(400).json({ message: "Note must be 240 characters or fewer." });
    }

    const claimCode = crypto.randomBytes(24).toString("base64url");
    const claimCodeHash = crypto.createHash("sha256").update(claimCode).digest("hex");
    const result = await query(
      "INSERT INTO simulation_credits (address, amount, asset, network, claim_code_hash, status, spendable, is_on_chain, note) VALUES ($1, $2, 'FUSDT-SIM', 'TRON_MAINNET_SIMULATION', $3, 'SIMULATED', false, false, $4) RETURNING id, address, amount::text, note, created_at",
      [address, String(amount).trim(), claimCodeHash, note.trim()]
    );
    return res.status(201).json(publicCredit(result.rows[0], claimCode));
  } catch (error) {
    console.error("Simulation credit creation failed:", error.message);
    return res.status(500).json({ message: "Could not create simulation credit. Confirm the simulation_credits table exists in Neon." });
  }
}

export async function getSimulationCredit(req, res) {
  try {
    const { claimCode } = req.params;
    if (typeof claimCode !== "string" || claimCode.length < 24 || claimCode.length > 100) {
      return res.status(404).json({ message: "Simulation credit not found." });
    }
    const hash = crypto.createHash("sha256").update(claimCode).digest("hex");
    const result = await query(
      "SELECT id, address, amount::text, note, created_at FROM simulation_credits WHERE claim_code_hash = $1",
      [hash]
    );
    if (!result.rows[0]) return res.status(404).json({ message: "Simulation credit not found." });
    return res.json(publicCredit(result.rows[0]));
  } catch (error) {
    console.error("Simulation credit lookup failed:", error.message);
    return res.status(500).json({ message: "Could not retrieve simulation credit." });
  }
}
