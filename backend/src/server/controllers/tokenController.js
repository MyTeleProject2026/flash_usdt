import TronWeb from "tronweb";

const tronWeb = new TronWeb({
  fullHost: process.env.TRON_FULL_HOST || "https://api.trongrid.io"
});
const USDT_CONTRACT = process.env.TRON_USDT_CONTRACT || "TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t";

function formatUsdt(rawValue) {
  const raw = BigInt(rawValue.toString());
  const whole = raw / 1000000n;
  const fraction = (raw % 1000000n).toString().padStart(6, "0").replace(/0+$/, "");
  return fraction ? whole.toString() + "." + fraction : whole.toString();
}

export const getBalance = async (req, res) => {
  try {
    const address = req.query.address || req.body?.address;
    if (typeof address !== "string" || !tronWeb.isAddress(address)) {
      return res.status(400).json({ message: "A valid TRON address is required." });
    }
    const contract = await tronWeb.contract().at(USDT_CONTRACT);
    const rawBalance = await contract.balanceOf(address).call();
    return res.status(200).json({
      address,
      asset: "USDT",
      network: "TRON_MAINNET",
      contractAddress: USDT_CONTRACT,
      balance: formatUsdt(rawBalance),
      decimals: 6,
      verifiedOnChain: true,
      spendableStatus: "Wallet token balance; subject to the wallet's own controls."
    });
  } catch (error) {
    return res.status(502).json({ message: "Could not verify the USDT balance from TRON Mainnet." });
  }
};

// These operations remain disabled: the previous versions returned success
// messages despite their blockchain calls being commented out.
const disabled = (res) => res.status(501).json({
  status: "NOT_IMPLEMENTED",
  message: "This operation is disabled. No blockchain transaction was sent and no token balance was changed."
});

export const transfer = async (_req, res) => disabled(res);
export const mint = async (_req, res) => disabled(res);
export const burn = async (_req, res) => disabled(res);
export const getAllowance = async (_req, res) => disabled(res);
export const approve = async (_req, res) => disabled(res);
export const transferFrom = async (_req, res) => disabled(res);
