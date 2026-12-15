import TronWeb from "tronweb";

function formatToken(rawValue, decimals) {
  const raw = BigInt(rawValue.toString());
  const divisor = 10n ** BigInt(decimals);
  const whole = raw / divisor;
  const fraction = (raw % divisor).toString().padStart(decimals, "0").replace(/0+$/, "");
  return fraction ? whole.toString() + "." + fraction : whole.toString();
}

export const getBalance = async (req, res) => {
  try {
    const network = String(req.query.network || "mainnet").toLowerCase();
    if (!["mainnet", "testnet"].includes(network)) {
      return res.status(400).json({ message: "network must be mainnet or testnet." });
    }

    const isTestnet = network === "testnet";
    const fullHost = isTestnet
      ? (process.env.TRON_TESTNET_FULL_HOST || "https://nile.trongrid.io")
      : (process.env.TRON_FULL_HOST || "https://api.trongrid.io");
    const contractAddress = isTestnet
      ? process.env.TRON_TESTNET_USDT_CONTRACT
      : (process.env.TRON_USDT_CONTRACT || "TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t");

    if (!contractAddress) {
      return res.status(503).json({
        message: "No test token contract is configured. Deploy or select a clearly labelled test token contract first.",
        network: "TRON_NILE_TESTNET"
      });
    }

    const tronWeb = new TronWeb({ fullHost });
    const address = req.query.address;
    if (typeof address !== "string" || !tronWeb.isAddress(address)) {
      return res.status(400).json({ message: "A valid TRON address is required." });
    }
    if (!tronWeb.isAddress(contractAddress)) {
      return res.status(503).json({ message: "The configured token contract address is invalid." });
    }

    const contract = await tronWeb.contract().at(contractAddress);
    const [rawBalance, symbol, decimalsValue] = await Promise.all([
      contract.balanceOf(address).call(),
      contract.symbol().call(),
      contract.decimals().call()
    ]);
    const decimals = Number(decimalsValue);
    if (!Number.isInteger(decimals) || decimals < 0 || decimals > 18) {
      return res.status(502).json({ message: "Token contract returned invalid decimals." });
    }
    return res.status(200).json({
      address,
      asset: String(symbol),
      network: isTestnet ? "TRON_NILE_TESTNET" : "TRON_MAINNET",
      contractAddress,
      balance: formatToken(rawBalance, decimals),
      decimals,
      verifiedOnChain: true,
      testAsset: isTestnet,
      spendableStatus: isTestnet
        ? "Testnet tokens only; no mainnet value."
        : "Actual on-chain token balance; transfers require wallet-owner authorization."
    });
  } catch (error) {
    return res.status(502).json({ message: "Could not verify the token balance from the selected TRON network." });
  }
};

// These write operations remain disabled. No server-side private key is held,
// and a successful API response must never be confused with a signed transfer.
const disabled = (res) => res.status(501).json({
  status: "NOT_IMPLEMENTED",
  message: "No transaction was signed or broadcast. Use the wallet owner's transaction confirmation flow."
});

export const transfer = async (_req, res) => disabled(res);
export const mint = async (_req, res) => disabled(res);
export const burn = async (_req, res) => disabled(res);
export const getAllowance = async (_req, res) => disabled(res);
export const approve = async (_req, res) => disabled(res);
export const transferFrom = async (_req, res) => disabled(res);
