import express from "express";
import * as tokenController from "../controllers/tokenController.js";
import * as customTokenInspectionController from "../controllers/customTokenInspectionController.js";
import auth from "../middleware/auth.js";

const router = express.Router();

router.get("/balance", auth, tokenController.getBalance);
router.get("/custom/inspect", auth, customTokenInspectionController.inspectCustomToken);
router.get("/allowance", auth, tokenController.getAllowance);
router.post("/transfer", auth, tokenController.transfer);
router.post("/mint", auth, tokenController.mint);
router.post("/burn", auth, tokenController.burn);
router.post("/approve", auth, tokenController.approve);
router.post("/transferFrom", auth, tokenController.transferFrom);

export default router;
