import bcrypt from "bcrypt";
import jwt from "jsonwebtoken";
import asyncHandler from "express-async-handler";
import { query } from "../config/dbconnection.js";

function createToken(userId) {
  if (!process.env.JWT_SECRET) throw new Error("JWT_SECRET is not configured.");
  return jwt.sign({ userId }, process.env.JWT_SECRET, { expiresIn: "7d" });
}

export const register = asyncHandler(async (req, res) => {
  const { name, email, password } = req.body || {};
  if (!name || !email || typeof password !== "string" || password.length < 8) {
    return res.status(400).json({ message: "Name, email, and a password of at least 8 characters are required." });
  }
  const normalizedEmail = String(email).trim().toLowerCase();
  const passwordHash = await bcrypt.hash(password, 12);
  try {
    const result = await query(
      "INSERT INTO app_users (name, email, password_hash) VALUES ($1, $2, $3) RETURNING id, name, email, tron_address",
      [String(name).trim(), normalizedEmail, passwordHash]
    );
    const user = result.rows[0];
    return res.status(201).json({
      token: createToken(String(user.id)),
      user: { userId: user.id, name: user.name, email: user.email, address: user.tron_address, walletConnected: Boolean(user.tron_address) }
    });
  } catch (error) {
    if (error.code === "23505") return res.status(409).json({ message: "User already exists." });
    throw error;
  }
});

export const login = asyncHandler(async (req, res) => {
  const { email, password } = req.body || {};
  if (!email || typeof password !== "string") return res.status(400).json({ message: "Email and password are required." });
  const result = await query("SELECT id, name, email, password_hash, tron_address FROM app_users WHERE email = $1", [String(email).trim().toLowerCase()]);
  const user = result.rows[0];
  if (!user || !(await bcrypt.compare(password, user.password_hash))) return res.status(401).json({ message: "Invalid email or password." });
  return res.status(200).json({
    token: createToken(String(user.id)),
    user: { userId: user.id, name: user.name, email: user.email, address: user.tron_address, walletConnected: Boolean(user.tron_address) }
  });
});
