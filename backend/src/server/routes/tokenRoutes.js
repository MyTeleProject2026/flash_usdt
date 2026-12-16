import express from "express";
import * as tokenController from "../controllers/tokenController.js";
import * as customTokenInspectionController from "../controllers/customTokenInspectionController.js";
import * as portfolioController from "../controllers/portfolioController.js";
import rateLimit from "express-rate-limit";
import auth from "../middleware/auth.js";

const router = express.Router();

const readOnlyChainLimiter = rateLimit({ windowMs: 60 * 1000, limit: 30, standardHeaders: "draft-7", legacyHeaders: false, message: { message: "Too many chain inspection requests. Try again shortly." } });

router.get("/balance", auth, tokenController.getBalance);
router.get("/portfolio", auth, readOnlyChainLimiter, portfolioController.getPortfolio);
router.get("/custom/inspect", auth, readOnlyChainLimiter, customTokenInspectionController.inspectCustomToken);
router.get("/transaction/:txId/verify", auth, readOnlyChainLimiter, customTokenInspectionController.verifyTransaction);
router.get("/allowance", auth, tokenController.getAllowance);
router.get("/inspect", auth, tokenController.inspectContract);
router.post("/simulate-mint", auth, tokenController.simulateMint);
router.post("/transfer", auth, tokenController.transfer);
router.post("/mint", auth, tokenController.mint);
router.post("/burn", auth, tokenController.burn);
router.post("/approve", auth, tokenController.approve);
router.post("/transferFrom", auth, tokenController.transferFrom);

export default router;
