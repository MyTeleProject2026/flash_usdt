import crypto from "node:crypto";
import TronWeb from "tronweb";
import { query } from "../config/dbconnection.js";

const tronWeb = new TronWeb({ fullHost: process.env.TRON_FULL_HOST || "https://api.trongrid.io" });
function validAmount(value) {
  if (typeof value !== "string" && typeof value !== "number") return false;
  const text = String(value).trim();
  return /^(?:0|[1-9]\\d{0,11})(?:\\.\\d{1,6})?$/.test(text) && Number(text) > 0;
}

export async function createSimulationCredit(req, res) {
  try {
    const { address, amount, note = "" } = req.body || {};
    if (typeof address !== "string" || !tronWeb.isAddress(address)) return res.status(400).json({ message: "A valid TRON address is required." });
    if (!validAmount(amount)) return res.status(400).json({ message: "Amount must be positive and have no more than 6 decimal places." });
    if (typeof note !== "string" || note.length > 240) return res.status(400).json({ message: "Note must be 240 characters or fewer." });
    const claimCode = crypto.randomBytes(24).toString("base64url");
    const claimCodeHash = crypto.createHash("sha256").update(claimCode).digest("hex");
    const result = await query(
      "INSERT INTO simulation_credits (address, amount, claim_code_hash, note) VALUES ($1, $2, $3, $4) RETURNING id, address, amount::text, created_at",
      [address, String(amount), claimCodeHash, note]
    );
    const credit = result.rows[0];
    return res.status(201).json({
      id: credit.id, address: credit.address, amount: credit.amount, asset: "USDT", network: "TRON_MAINNET",
      status: "SIMULATED — NOT ON-CHAIN USDT", spendable: false, isOnChain: false, claimCode, createdAt: credit.created_at
    });
  } catch {
    return res.status(500).json({ message: "Could not create simulation credit." });
  }
}

export async function getSimulationCredit(req, res) {
  try {
    const { claimCode } = req.params;
    if (typeof claimCode !== "string" || claimCode.length < 24 || claimCode.length > 100) return res.status(404).json({ message: "Simulation credit not found." });
    const hash = crypto.createHash("sha256").update(claimCode).digest("hex");
    const result = await query(
      "SELECT address, amount::text, note, created_at FROM simulation_credits WHERE claim_code_hash = $1",
      [hash]
    );
    const credit = result.rows[0];
    if (!credit) return res.status(404).json({ message: "Simulation credit not found." });
    return res.json({
      address: credit.address, amount: credit.amount, asset: "USDT", network: "TRON_MAINNET",
      status: "SIMULATED — NOT ON-CHAIN USDT", spendable: false, isOnChain: false,
      note: credit.note, createdAt: credit.created_at
    });
  } catch {
    return res.status(500).json({ message: "Could not retrieve simulation credit." });
  }
}
