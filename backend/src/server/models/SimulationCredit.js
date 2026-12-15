import { Schema, model } from "mongoose";

const simulationCreditSchema = new Schema({
  address: { type: String, required: true, index: true },
  amount: { type: String, required: true },
  asset: { type: String, enum: ["USDT"], default: "USDT" },
  network: { type: String, enum: ["TRON_MAINNET"], default: "TRON_MAINNET" },
  claimCodeHash: { type: String, required: true, unique: true, select: false },
  status: { type: String, enum: ["SIMULATED"], default: "SIMULATED" },
  spendable: { type: Boolean, default: false },
  isOnChain: { type: Boolean, default: false },
  note: { type: String, maxlength: 240, default: "" }
}, { timestamps: true });

export default model("SimulationCredit", simulationCreditSchema);
