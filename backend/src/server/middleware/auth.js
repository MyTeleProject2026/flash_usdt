import jwt from "jsonwebtoken";
import { query } from "../config/dbconnection.js";

export default async function auth(req, res, next) {
  try {
    const header = req.headers.authorization || "";
    if (!header.startsWith("Bearer ")) return res.status(401).json({ message: "Authentication required." });
    if (!process.env.JWT_SECRET) return res.status(503).json({ message: "Authentication is not configured." });
    const payload = jwt.verify(header.slice(7), process.env.JWT_SECRET);
    const result = await query("SELECT id, name, email, tron_address FROM app_users WHERE id = $1", [payload.userId]);
    if (!result.rows[0]) return res.status(401).json({ message: "Invalid authentication token." });
    req.user = result.rows[0];
    return next();
  } catch {
    return res.status(401).json({ message: "Invalid or expired authentication token." });
  }
}
