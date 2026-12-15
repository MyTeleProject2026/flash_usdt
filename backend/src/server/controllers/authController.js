import bcrypt from "bcrypt";
import jwt from "jsonwebtoken";
import User from "../models/User.js";
import asyncHandler from "express-async-handler";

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
  const existingUser = await User.findOne({ email: normalizedEmail });
  if (existingUser) return res.status(409).json({ message: "User already exists." });

  const hashedPassword = await bcrypt.hash(password, 12);
  const user = await User.create({ name: String(name).trim(), email: normalizedEmail, password: hashedPassword, transactions: [] });
  return res.status(201).json({
    token: createToken(user._id.toString()),
    user: { userId: user._id, name: user.name, email: user.email, address: null, walletConnected: false }
  });
});

export const login = asyncHandler(async (req, res) => {
  const { email, password } = req.body || {};
  if (!email || typeof password !== "string") {
    return res.status(400).json({ message: "Email and password are required." });
  }
  const user = await User.findOne({ email: String(email).trim().toLowerCase() }).select("+password");
  if (!user || !(await bcrypt.compare(password, user.password))) {
    return res.status(401).json({ message: "Invalid email or password." });
  }
  return res.status(200).json({
    token: createToken(user._id.toString()),
    user: { userId: user._id, name: user.name, email: user.email, address: user.address || null, walletConnected: Boolean(user.address) }
  });
});
