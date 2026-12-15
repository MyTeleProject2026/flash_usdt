import express from "express";
import auth from "../middleware/auth.js";
import { createSimulationCredit, getSimulationCredit } from "../controllers/simulationCreditController.js";

const router = express.Router();

// Creation is restricted to signed-in platform users. Claim lookup is public
// so a recipient can verify a simulation without creating an account.
router.post("/", auth, createSimulationCredit);
router.get("/:claimCode", getSimulationCredit);

export default router;
