import express from "express";
import simulationAdmin from "../middleware/simulationAdmin.js";
import { createSimulationCredit, getSimulationCredit } from "../controllers/simulationCreditController.js";

const router = express.Router();

router.post("/", simulationAdmin, createSimulationCredit);
router.get("/:claimCode", getSimulationCredit);

export default router;
