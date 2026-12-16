import TronWeb from "tronweb";

const OFFICIAL_TRON_USDT = "TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t";

function formatUnits(rawValue, decimals) {
  const raw = BigInt(rawValue.toString());
  const divisor = 10n ** BigInt(decimals);
  const whole = raw / divisor;
  const fraction = (raw % divisor).toString().padStart(decimals, "0").replace(/0+$/, "");
  return fraction ? whole.toString() + "." + fraction : whole.toString();
}

// Read-only TRON Mainnet portfolio snapshot. No transaction methods are called.
export const getPortfolio = async (req, res) => {
  try {
    const walletAddress = req.query.walletAddress;
    const contractsInput = req.query.contracts || "";
    if (typeof walletAddress !== "string") {
      return res.status(400).json({ message: "A valid TRON wallet address is required." });
    }

    const tronWeb = new TronWeb({
      fullHost: process.env.TRON_FULL_HOST || "https://api.trongrid.io"
    });
    if (!tronWeb.isAddress(walletAddress)) {
      return res.status(400).json({ message: "walletAddress must be a valid TRON address." });
    }

    const contractAddresses = String(contractsInput)
      .split(",").map((value) => value.trim()).filter(Boolean);
    if (contractAddresses.length > 8) {
      return res.status(400).json({ message: "Inspect up to 8 custom token contracts per request." });
    }
    for (const address of contractAddresses) {
      if (!tronWeb.isAddress(address)) {
        return res.status(400).json({ message: "One or more custom token contract addresses are invalid." });
      }
    }

    const [trxBalanceRaw, usdtContract] = await Promise.all([
      tronWeb.trx.getBalance(walletAddress),
      tronWeb.contract().at(OFFICIAL_TRON_USDT)
    ]);
    const [usdtSymbol, usdtDecimals, usdtRaw] = await Promise.all([
      usdtContract.symbol().call(),
      usdtContract.decimals().call(),
      usdtContract.balanceOf(walletAddress).call()
    ]);
    if (String(usdtSymbol) !== "USDT" || Number(usdtDecimals) !== 6) {
      return res.status(502).json({ message: "The official TRON USDT contract identity check failed." });
    }

    const assets = [
      {
        assetType: "NATIVE",
        name: "TRON",
        symbol: "TRX",
        network: "TRON_MAINNET",
        contractAddress: null,
        decimals: 6,
        rawBalance: trxBalanceRaw.toString(),
        balance: formatUnits(trxBalanceRaw, 6),
        issuerIdentity: "TRON_NATIVE_ASSET",
        priceUsd: null,
        valueUsd: null
      },
      {
        assetType: "TRC20",
        name: "Tether USD",
        symbol: "USDT",
        network: "TRON_MAINNET",
        contractAddress: OFFICIAL_TRON_USDT,
        decimals: 6,
        rawBalance: usdtRaw.toString(),
        balance: formatUnits(usdtRaw, 6),
        issuerIdentity: "OFFICIAL_TETHER_TRON_CONTRACT",
        priceUsd: null,
        valueUsd: null
      }
    ];

    const uniqueCustom = [...new Set(contractAddresses)]
      .filter((address) => address !== OFFICIAL_TRON_USDT);
    const customResults = await Promise.all(uniqueCustom.map(async (contractAddress) => {
      try {
        const contract = await tronWeb.contract().at(contractAddress);
        const [symbolValue, decimalsValue, nameValue, rawBalance] = await Promise.all([
          contract.symbol().call(),
          contract.decimals().call(),
          contract.name().call().catch(() => null),
          contract.balanceOf(walletAddress).call()
        ]);
        const decimals = Number(decimalsValue);
        if (!Number.isInteger(decimals) || decimals < 0 || decimals > 18) {
          throw new Error("Invalid token decimals.");
        }
        return {
          assetType: "CUSTOM_TRC20",
          name: nameValue === null ? null : String(nameValue),
          symbol: String(symbolValue),
          network: "TRON_MAINNET",
          contractAddress,
          decimals,
          rawBalance: rawBalance.toString(),
          balance: formatUnits(rawBalance, decimals),
          issuerIdentity: "UNVERIFIED_CUSTOM_CONTRACT",
          priceUsd: null,
          valueUsd: null,
          readStatus: "READ_FROM_CHAIN",
          warning: "Custom token metadata does not establish issuer identity or USD market value."
        };
      } catch {
        return {
          assetType: "CUSTOM_TRC20",
          name: null,
          symbol: null,
          network: "TRON_MAINNET",
          contractAddress,
          decimals: null,
          rawBalance: null,
          balance: null,
          issuerIdentity: "UNVERIFIED_CUSTOM_CONTRACT",
          priceUsd: null,
          valueUsd: null,
          readStatus: "UNAVAILABLE",
          warning: "The contract did not return the required TRC-20 read methods."
        };
      }
    }));

    return res.status(200).json({
      network: "TRON_MAINNET",
      walletAddress,
      snapshotAt: new Date().toISOString(),
      readOnly: true,
      assets: [...assets, ...customResults],
      valuation: {
        currency: "USD",
        total: null,
        status: "NOT_CALCULATED_NO_VERIFIED_PRICE_SOURCE",
        message: "USD portfolio value is not calculated because this endpoint does not use a verified market-price source."
      },
      warning: "Balances are read from TRON Mainnet. Custom tokens are identified by their exact contract address and are not represented as Tether USDT."
    });
  } catch {
    return res.status(502).json({
      message: "Could not read this wallet portfolio from TRON Mainnet.",
      readOnly: true
    });
  }
};
