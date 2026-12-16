import express from "express";
import * as tokenController from "../controllers/tokenController.js";
import auth from "../middleware/auth.js";

const router = express.Router();

router.get("/balance", auth, tokenController.getBalance);
router.get("/allowance", auth, tokenController.getAllowance);
router.get("/inspect", auth, tokenController.inspectContract);
router.post("/simulate-mint", auth, tokenController.simulateMint);
router.post("/transfer", auth, tokenController.transfer);
router.post("/mint", auth, tokenController.mint);
router.post("/burn", auth, tokenController.burn);
router.post("/approve", auth, tokenController.approve);
router.post("/transferFrom", auth, tokenController.transferFrom);

export default router;
