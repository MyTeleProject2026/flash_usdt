import express from "express";
import * as tokenController from "../controllers/tokenController.js";
import * as customTokenInspectionController from "../controllers/customTokenInspectionController.js";
import * as portfolioController from "../controllers/portfolioController.js";
import auth from "../middleware/auth.js";
import rateLimit from "express-rate-limit";

const router = express.Router();

// Bound public-chain RPC usage for authenticated custom-token inspections.
const customInspectionLimiter = rateLimit({
  windowMs: 60 * 1000,
  limit: 30,
  standardHeaders: "draft-7",
  legacyHeaders: false,
  message: { message: "Too many token inspections. Please try again shortly." },
});

router.get("/balance", auth, tokenController.getBalance);
router.get("/portfolio", auth, customInspectionLimiter, portfolioController.getPortfolio);
router.get("/custom/inspect", auth, customInspectionLimiter, customTokenInspectionController.inspectCustomToken);
router.get("/transaction/:txId/verify", auth, customInspectionLimiter, customTokenInspectionController.verifyTransaction);
router.get("/allowance", auth, tokenController.getAllowance);
router.post("/transfer", auth, tokenController.transfer);
router.post("/mint", auth, tokenController.mint);
router.post("/burn", auth, tokenController.burn);
router.post("/approve", auth, tokenController.approve);
router.post("/transferFrom", auth, tokenController.transferFrom);

export default router;
