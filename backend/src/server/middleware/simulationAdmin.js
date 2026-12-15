import crypto from "node:crypto";

export default function simulationAdmin(req, res, next) {
  const configuredToken = process.env.SIMULATION_CREDIT_ADMIN_TOKEN;
  const supplied = req.headers.authorization?.startsWith("Bearer ")
    ? req.headers.authorization.slice(7)
    : "";

  if (!configuredToken) {
    return res.status(503).json({ message: "Simulation credit administration is not configured." });
  }

  const expected = Buffer.from(configuredToken);
  const actual = Buffer.from(supplied);
  if (expected.length !== actual.length || !crypto.timingSafeEqual(expected, actual)) {
    return res.status(401).json({ message: "Unauthorized." });
  }

  next();
}
