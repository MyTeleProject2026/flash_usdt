import "dotenv/config";
import express from "express";
import connectDb from "./config/dbconnection.js";
import cors from "cors";
import authRoutes from "./routes/authRoutes.js";
import tokenRoutes from "./routes/tokenRoutes.js";
import simulationCreditRoutes from "./routes/simulationCreditRoutes.js";

const app = express();
const port = process.env.PORT || 3002;

app.use(express.json({ limit: "32kb" }));
app.use(express.urlencoded({ extended: true, limit: "32kb" }));

const allowedOrigins = (process.env.FRONTEND_URL || "").split(",").map((value) => value.trim()).filter(Boolean);
app.use(cors({
  origin: (origin, callback) => {
    if (!origin || allowedOrigins.length === 0 || allowedOrigins.includes("*") || allowedOrigins.includes(origin)) {
      return callback(null, true);
    }
    return callback(new Error("Origin not allowed by CORS."));
  },
  methods: ["GET", "POST", "PUT", "DELETE"],
  allowedHeaders: ["Content-Type", "Authorization"]
}));

app.get("/", (_req, res) => res.json({ status: "ok", service: "flash-usdt-backend" }));
app.use("/api/auth", authRoutes);
app.use("/api/token", tokenRoutes);
app.use("/api/simulation-credits", simulationCreditRoutes);

const start = async () => {
  await connectDb();
  app.listen(port, "0.0.0.0", () => console.log(`Server listening on port ${port}`));
};

start().catch((error) => {
  console.error("Server startup failed:", error.message);
  process.exit(1);
});
