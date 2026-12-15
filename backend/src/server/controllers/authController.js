import bcrypt from "bcrypt";
import jwt from "jsonwebtoken";
import asyncHandler from "express-async-handler";
import { query } from "../config/dbconnection.js";

function createToken(userId) {
  if (!process.env.JWT_SECRET || process.env.JWT_SECRET.length < 32) {
    throw new Error("JWT_SECRET must contain at least 32 characters.");
  }
  return jwt.sign({ userId }, process.env.JWT_SECRET, { expiresIn: "7d", algorithm: "HS256" });
}

export const register = asyncHandler(async (req, res) => {
  const { name, email, password } = req.body || {};
  if (typeof name !== "string" || !name.trim() || name.trim().length > 80 ||
      typeof email !== "string" || email.trim().length > 254 ||
      !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email.trim()) ||
      typeof password !== "string" || password.length < 8 ||
      Buffer.byteLength(password, "utf8") > 72) {
    return res.status(400).json({ message: "Enter a valid name and email, and a password between 8 and 72 UTF-8 bytes." });
  }
  const normalizedEmail = email.trim().toLowerCase();
  const passwordHash = await bcrypt.hash(password, 12);
  try {
    const result = await query(
      "INSERT INTO app_users (name, email, password_hash) VALUES ($1, $2, $3) RETURNING id, name, email, tron_address",
      [name.trim(), normalizedEmail, passwordHash]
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
  if (typeof email !== "string" || email.trim().length > 254 ||
      typeof password !== "string" || Buffer.byteLength(password, "utf8") > 72) {
    return res.status(400).json({ message: "Valid email and password are required." });
  }
  const result = await query(
    "SELECT id, name, email, password_hash, tron_address FROM app_users WHERE email = $1",
    [email.trim().toLowerCase()]
  );
  const user = result.rows[0];
  if (!user || !(await bcrypt.compare(password, user.password_hash))) {
    return res.status(401).json({ message: "Invalid email or password." });
  }
  return res.status(200).json({
    token: createToken(String(user.id)),
    user: { userId: user.id, name: user.name, email: user.email, address: user.tron_address, walletConnected: Boolean(user.tron_address) }
  });
});

export const me = asyncHandler(async (req, res) => {
  const result = await query(
    "SELECT id, name, email, tron_address FROM app_users WHERE id = $1",
    [req.user?.userId]
  );
  if (!result.rows[0]) return res.status(404).json({ message: "Account not found." });
  const user = result.rows[0];
  return res.status(200).json({
    user: { userId: user.id, name: user.name, email: user.email, address: user.tron_address, walletConnected: Boolean(user.tron_address) }
  });
});
