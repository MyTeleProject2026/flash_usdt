import TronWeb from "tronweb";

const OFFICIAL_TRON_USDT = "TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t";

function formatUnits(rawValue, decimals) {
  const raw = BigInt(rawValue.toString());
  const divisor = 10n ** BigInt(decimals);
  const whole = raw / divisor;
  const fraction = (raw % divisor).toString().padStart(decimals, "0").replace(/0+$/, "");
  return fraction ? whole.toString() + "." + fraction : whole.toString();
}

// Read-only inspection for a user-selected custom TRC-20 contract.
// This endpoint never creates, signs, broadcasts, or modifies a transaction.
export const inspectCustomToken = async (req, res) => {
  try {
    const network = String(req.query.network || "mainnet").toLowerCase();
    if (!["mainnet", "testnet"].includes(network)) {
      return res.status(400).json({ message: "network must be mainnet or testnet." });
    }

    const fullHost = network === "testnet"
      ? (process.env.TRON_TESTNET_FULL_HOST || "https://nile.trongrid.io")
      : (process.env.TRON_FULL_HOST || "https://api.trongrid.io");
    const tronWeb = new TronWeb({ fullHost });
    const { contractAddress, walletAddress } = req.query;

    if (typeof contractAddress !== "string" || !tronWeb.isAddress(contractAddress)) {
      return res.status(400).json({ message: "A valid TRON token contract address is required." });
    }
    if (network === "mainnet" && contractAddress === OFFICIAL_TRON_USDT) {
      return res.status(400).json({
        message: "This endpoint is for custom tokens only; official Tether USDT is deliberately excluded."
      });
    }
    if (walletAddress !== undefined &&
        (typeof walletAddress !== "string" || !tronWeb.isAddress(walletAddress))) {
      return res.status(400).json({ message: "walletAddress must be a valid TRON address." });
    }

    const contract = await tronWeb.contract().at(contractAddress);
    const [symbolValue, decimalsValue, nameValue, supplyValue, balanceValue] = await Promise.all([
      contract.symbol().call(),
      contract.decimals().call(),
      contract.name().call().catch(() => null),
      contract.totalSupply().call().catch(() => null),
      walletAddress ? contract.balanceOf(walletAddress).call() : Promise.resolve(null)
    ]);

    const decimals = Number(decimalsValue);
    if (!Number.isInteger(decimals) || decimals < 0 || decimals > 18) {
      return res.status(502).json({ message: "Contract returned invalid token decimals." });
    }

    return res.status(200).json({
      assetClassification: "CUSTOM_TRC20_TOKEN",
      network: network === "mainnet" ? "TRON_MAINNET" : "TRON_NILE_TESTNET",
      contractAddress,
      name: nameValue === null ? null : String(nameValue),
      symbol: String(symbolValue),
      decimals,
      totalSupply: supplyValue === null ? null : formatUnits(supplyValue, decimals),
      walletAddress: walletAddress || null,
      walletBalance: balanceValue === null ? null : formatUnits(balanceValue, decimals),
      readFromChain: true,
      contractSourceVerified: null,
      readOnly: true,
      marketPrice: null,
      marketPriceStatus: "NOT_PROVIDED_BY_THIS_ENDPOINT",
      warning: "A token symbol or name does not establish an affiliation with Tether or a USD market value. A successful RPC read does not establish that source code is verified. This endpoint only reads public contract data."
    });
  } catch {
    return res.status(502).json({
      message: "Could not inspect this contract. It may not implement the required TRC-20 read methods.",
      readOnly: true
    });
  }
};


// Read-only transaction verification. A transaction hash is never treated as
// proof of success until a confirmed receipt with SUCCESS is returned by TRON.
export const verifyTransaction = async (req, res) => {
  try {
    const network = String(req.query.network || "mainnet").toLowerCase();
    if (!["mainnet", "testnet"].includes(network)) {
      return res.status(400).json({ message: "network must be mainnet or testnet." });
    }
    const txId = String(req.params.txId || "").trim().toLowerCase();
    if (!/^[a-f0-9]{64}$/.test(txId)) {
      return res.status(400).json({ message: "A valid 64-character TRON transaction ID is required." });
    }
    const fullHost = network === "testnet"
      ? (process.env.TRON_TESTNET_FULL_HOST || "https://nile.trongrid.io")
      : (process.env.TRON_FULL_HOST || "https://api.trongrid.io");
    const tronWeb = new TronWeb({ fullHost });
    const [transaction, info] = await Promise.all([
      tronWeb.trx.getTransaction(txId),
      tronWeb.trx.getTransactionInfo(txId)
    ]);
    if (!transaction || !transaction.txID) {
      return res.status(404).json({ message: "Transaction was not found on the selected TRON network.", status: "NOT_FOUND" });
    }
    if (!info || !info.id || !info.blockNumber) {
      return res.status(200).json({
        txId, network: network === "mainnet" ? "TRON_MAINNET" : "TRON_NILE_TESTNET",
        status: "PENDING", confirmedOnChain: false, executionResult: null,
        message: "The transaction is visible but does not yet have a confirmed receipt."
      });
    }
    const currentBlock = await tronWeb.trx.getCurrentBlock();
    const currentHeight = Number(currentBlock?.block_header?.raw_data?.number || info.blockNumber);
    const confirmations = Math.max(0, currentHeight - Number(info.blockNumber) + 1);
    const executionResult = info.receipt?.result || null;
    const successful = executionResult === "SUCCESS";
    const failed = executionResult !== null && executionResult !== "SUCCESS";
    return res.status(200).json({
      txId, network: network === "mainnet" ? "TRON_MAINNET" : "TRON_NILE_TESTNET",
      status: successful ? "CONFIRMED_SUCCESS" : failed ? "CONFIRMED_FAILED" : "CONFIRMED_UNKNOWN",
      confirmedOnChain: true, executionResult,
      blockNumber: Number(info.blockNumber), confirmations,
      blockTime: info.blockTimeStamp ? new Date(Number(info.blockTimeStamp)).toISOString() : null,
      feeSun: info.fee ?? null,
      contractRet: transaction.ret?.[0]?.contractRet || null,
      logs: Array.isArray(info.log) ? info.log.length : 0,
      message: successful
        ? "TRON reports a confirmed successful transaction. Verify token-specific Transfer events and balances separately."
        : failed
          ? "TRON reports a confirmed failed transaction."
          : "The transaction is included in a block, but the execution result is unavailable; success is not asserted."
    });
  } catch {
    return res.status(502).json({ message: "Could not verify this transaction against the selected TRON network." });
  }
};
