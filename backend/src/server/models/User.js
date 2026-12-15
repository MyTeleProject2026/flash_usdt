import { Schema, model } from "mongoose";

const transactionSchema = new Schema({
  transactionType: { type: String, enum: ["send", "receive"], required: true },
  address: { type: String, required: true },
  amount: { type: Number, required: true },
  timestamp: { type: Date, default: Date.now }
});

const userSchema = new Schema({
  name: { type: String, required: true },
  email: { type: String, required: true, unique: true, lowercase: true, trim: true },
  password: { type: String, required: true, select: false },
  address: { type: String, default: null },
  transactions: [transactionSchema]
}, { timestamps: true });

export default model("User", userSchema);
