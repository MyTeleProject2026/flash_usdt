import express from "express";
import { rateLimit } from "express-rate-limit";
import auth from "../middleware/auth.js";
import { createSimulationCredit, getSimulationCredit, listMySimulationCredits } from "../controllers/simulationCreditController.js";

const router = express.Router();
const createLimit = rateLimit({
  windowMs: 60 * 60 * 1000,
  limit: 20,
  standardHeaders: "draft-7",
  legacyHeaders: false,
  message: { message: "Simulation creation limit reached. Try again later." }
});

router.post("/", auth, createLimit, createSimulationCredit);
router.get("/mine", auth, listMySimulationCredits);
router.get("/:claimCode", getSimulationCredit);

export default router;
