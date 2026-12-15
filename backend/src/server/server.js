import "dotenv/config";
import express from "express";
import cors from "cors";
import { rateLimit } from "express-rate-limit";
import connectDb, { query } from "./config/dbconnection.js";
import authRoutes from "./routes/authRoutes.js";
import tokenRoutes from "./routes/tokenRoutes.js";
import simulationCreditRoutes from "./routes/simulationCreditRoutes.js";

const app = express();
const port = Number(process.env.PORT || 3002);
const allowedOrigins = (process.env.FRONTEND_URL || "")
  .split(",").map((value) => value.trim()).filter(Boolean);

if (allowedOrigins.length === 0 || allowedOrigins.includes("*")) {
  throw new Error("FRONTEND_URL must contain explicit trusted frontend origins; wildcard CORS is not allowed.");
}

app.disable("x-powered-by");
app.set("trust proxy", 1);
app.use(express.json({ limit: "32kb" }));
app.use(express.urlencoded({ extended: true, limit: "32kb" }));
app.use(cors({
  origin(origin, callback) {
    if (!origin || allowedOrigins.includes(origin)) return callback(null, true);
    return callback(new Error("Origin not allowed by CORS."));
  },
  methods: ["GET", "POST", "OPTIONS"],
  allowedHeaders: ["Content-Type", "Authorization"],
  maxAge: 600
}));
app.use(rateLimit({
  windowMs: 60 * 1000,
  limit: 120,
  standardHeaders: "draft-7",
  legacyHeaders: false,
  message: { message: "Too many requests. Please try again shortly." }
}));

app.get("/", (_req, res) => res.json({ status: "ok", service: "flash-usdt-backend" }));
app.get("/healthz", async (_req, res) => {
  try {
    const result = await query("SELECT 1 AS database_ready");
    return res.status(200).json({
      status: "ok",
      service: "flash-usdt-backend",
      database: result.rows[0].database_ready === 1 ? "connected" : "unknown"
    });
  } catch {
    return res.status(503).json({ status: "error", database: "unavailable" });
  }
});

app.use("/api/auth", rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 10,
  standardHeaders: "draft-7",
  legacyHeaders: false,
  message: { message: "Too many authentication attempts. Wait 15 minutes and try again." }
}), authRoutes);
app.use("/api/token", tokenRoutes);
app.use("/api/simulation-credits", simulationCreditRoutes);

app.use((error, _req, res, _next) => {
  if (error.message === "Origin not allowed by CORS.") {
    return res.status(403).json({ message: "This website is not allowed to access the API." });
  }
  console.error("Unhandled request error:", error.message);
  return res.status(500).json({ message: "An unexpected server error occurred." });
});

const start = async () => {
  await connectDb();
  app.listen(port, "0.0.0.0", () => console.log(`Server listening on port ${port}`));
};

start().catch((error) => {
  console.error("Server startup failed:", error.message);
  process.exit(1);
});
