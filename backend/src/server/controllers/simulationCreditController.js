import crypto from "node:crypto";
import TronWeb from "tronweb";
import { query } from "../config/dbconnection.js";

const tronWeb = new TronWeb({ fullHost: process.env.TRON_FULL_HOST || "https://api.trongrid.io" });
const MAX_SIMULATION_AMOUNT = 1000000;

function validAmount(value) {
  if (typeof value !== "string" && typeof value !== "number") return false;
  const text = String(value).trim();
  if (!/^(?:0|[1-9]\d{0,11})(?:\.\d{1,6})?$/.test(text)) return false;
  const amount = Number(text);
  return Number.isFinite(amount) && amount > 0 && amount <= MAX_SIMULATION_AMOUNT;
}

function publicCredit(credit, claimCode) {
  const createdAt = new Date(credit.created_at);
  const expiresAt = new Date(credit.expires_at);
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
    if (typeof address !== "string" || !tronWeb.isAddress(address.trim())) {
      return res.status(400).json({ message: "Enter a valid external TRON recipient address." });
    }
    if (!validAmount(amount)) {
      return res.status(400).json({ message: "Amount must be greater than zero, no more than 1,000,000, and have at most 6 decimal places." });
    }
    if (typeof note !== "string" || note.length > 240) {
      return res.status(400).json({ message: "Note must be 240 characters or fewer." });
    }
    if (!req.user?.id) return res.status(401).json({ message: "A signed-in sender account is required." });

    const claimCode = crypto.randomBytes(32).toString("base64url");
    const claimCodeHash = crypto.createHash("sha256").update(claimCode).digest("hex");
    const result = await query(
      "INSERT INTO simulation_credits (sender_user_id, address, amount, asset, network, claim_code_hash, status, spendable, is_on_chain, note, expires_at) VALUES ($1, $2, $3, 'FUSDT-SIM', 'TRON_MAINNET_SIMULATION', $4, 'SIMULATED', false, false, $5, NOW() + INTERVAL '24 hours') RETURNING id, address, amount::text, note, created_at, expires_at",
      [req.user.id, address.trim(), String(amount).trim(), claimCodeHash, note.trim()]
    );
    return res.status(201).json(publicCredit(result.rows[0], claimCode));
  } catch (error) {
    console.error("Simulation credit creation failed:", error.message);
    return res.status(500).json({ message: "Could not create the simulation record." });
  }
}

export async function listMySimulationCredits(req, res) {
  try {
    const result = await query(
      "SELECT id, address, amount::text, note, created_at, expires_at FROM simulation_credits WHERE sender_user_id = $1 ORDER BY created_at DESC LIMIT 100",
      [req.user.id]
    );
    return res.json({ items: result.rows.map((row) => publicCredit(row)), limit: 100 });
  } catch (error) {
    console.error("Simulation credit history failed:", error.message);
    return res.status(500).json({ message: "Could not retrieve your simulation history." });
  }
}

export async function getSimulationCredit(req, res) {
  try {
    const { claimCode } = req.params;
    if (typeof claimCode !== "string" || claimCode.length < 32 || claimCode.length > 100) {
      return res.status(404).json({ message: "Simulation record not found." });
    }
    const hash = crypto.createHash("sha256").update(claimCode).digest("hex");
    const result = await query(
      "SELECT id, address, amount::text, note, created_at, expires_at FROM simulation_credits WHERE claim_code_hash = $1",
      [hash]
    );
    if (!result.rows[0]) return res.status(404).json({ message: "Simulation record not found." });
    return res.json(publicCredit(result.rows[0]));
  } catch (error) {
    console.error("Simulation credit lookup failed:", error.message);
    return res.status(500).json({ message: "Could not retrieve the simulation record." });
  }
}
