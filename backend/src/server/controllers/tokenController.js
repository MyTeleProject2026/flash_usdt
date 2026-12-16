import TronWeb from "tronweb";

const OFFICIAL_TRON_USDT = "TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t";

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
      : OFFICIAL_TRON_USDT;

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
    if (!isTestnet && (String(symbol) !== "USDT" || decimals !== 6 || contractAddress !== OFFICIAL_TRON_USDT)) {
      return res.status(502).json({ message: "The official TRON USDT contract identity could not be verified." });
    }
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

// Build an unsigned TRC-20 transfer. The wallet owner must review and sign it
// in their own wallet; this server never receives or stores a private key.
export const transfer = async (req, res) => {
  try {
    const { from, to, amount, network = "mainnet" } = req.body || {};
    const selectedNetwork = String(network).toLowerCase();
    if (!["mainnet", "testnet"].includes(selectedNetwork)) {
      return res.status(400).json({ message: "network must be mainnet or testnet." });
    }
    const isTestnet = selectedNetwork === "testnet";
    const fullHost = isTestnet
      ? (process.env.TRON_TESTNET_FULL_HOST || "https://nile.trongrid.io")
      : (process.env.TRON_FULL_HOST || "https://api.trongrid.io");
    const contractAddress = isTestnet
      ? process.env.TRON_TESTNET_USDT_CONTRACT
      : (process.env.TRON_USDT_CONTRACT || "TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t");
    if (!contractAddress) {
      return res.status(503).json({ message: "A test-only TRC-20 contract must be configured before testnet transfers." });
    }
    const tronWeb = new TronWeb({ fullHost });
    if (typeof from !== "string" || !tronWeb.isAddress(from) ||
        typeof to !== "string" || !tronWeb.isAddress(to)) {
      return res.status(400).json({ message: "Valid sender and recipient TRON addresses are required." });
    }
    if (from === to) return res.status(400).json({ message: "Sender and recipient must be different." });
    if (typeof amount !== "string" || !/^(?:0|[1-9]\d{0,11})(?:\.\d{1,6})?$/.test(amount) || Number(amount) <= 0) {
      return res.status(400).json({ message: "Enter a positive amount with up to 6 decimal places." });
    }
    const contract = await tronWeb.contract().at(contractAddress);
    const decimals = Number(await contract.decimals().call());
    const symbol = String(await contract.symbol().call());
    if (!isTestnet && (symbol !== "USDT" || decimals !== 6 || contractAddress !== OFFICIAL_TRON_USDT)) {
      return res.status(502).json({ message: "The official TRON USDT contract identity could not be verified." });
    }
    if (!Number.isInteger(decimals) || decimals < 0 || decimals > 18) {
      return res.status(502).json({ message: "Token contract returned invalid decimals." });
    }
    const parts = amount.split(".");
    const fraction = (parts[1] || "").padEnd(decimals, "0");
    if ((parts[1] || "").length > decimals) {
      return res.status(400).json({ message: "Amount has more decimal places than this token supports." });
    }
    const units = (BigInt(parts[0]) * (10n ** BigInt(decimals)) + BigInt(fraction || "0")).toString();
    const rawBalance = await contract.balanceOf(from).call();
    if (BigInt(rawBalance.toString()) < BigInt(units)) {
      return res.status(400).json({ message: "Insufficient on-chain token balance." });
    }
    const built = await tronWeb.transactionBuilder.triggerSmartContract(
      contractAddress,
      "transfer(address,uint256)",
      { feeLimit: 100000000, callValue: 0, shouldPollResponse: false },
      [
        { type: "address", value: to },
        { type: "uint256", value: units }
      ],
      from
    );
    if (!built || !built.result || !built.result.result || !built.transaction) {
      return res.status(502).json({ message: "Could not construct unsigned transfer transaction." });
    }
    return res.status(200).json({
      status: "UNSIGNED_TRANSACTION",
      message: "Review this transaction and sign it with the sender wallet. Nothing has been broadcast.",
      network: isTestnet ? "TRON_NILE_TESTNET" : "TRON_MAINNET",
      asset: symbol,
      contractAddress,
      from,
      to,
      amount,
      transaction: built.transaction,
      requiresWalletSignature: true,
      broadcast: false
    });
  } catch (error) {
    return res.status(502).json({ message: "Unable to prepare transaction. Check the network, token contract, and wallet balance." });
  }
};

export const mint = async (_req, res) => res.status(403).json({ message: "Token minting is disabled." });
export const burn = async (_req, res) => res.status(403).json({ message: "Token burning is disabled." });
export const getAllowance = async (req, res) => {
  try {
    const network = String(req.query.network || "mainnet").toLowerCase();
    if (!["mainnet", "testnet"].includes(network)) return res.status(400).json({ message: "network must be mainnet or testnet." });
    const fullHost = network === "testnet"
      ? (process.env.TRON_TESTNET_FULL_HOST || "https://nile.trongrid.io")
      : (process.env.TRON_FULL_HOST || "https://api.trongrid.io");
    const tronWeb = new TronWeb({ fullHost });
    const { owner, spender, contractAddress } = req.query;
    if (![owner, spender, contractAddress].every(v => typeof v === "string" && tronWeb.isAddress(v))) {
      return res.status(400).json({ message: "Valid owner, spender and TRC-20 contract addresses are required." });
    }
    const contract = await tronWeb.contract().at(contractAddress);
    const [raw, symbol, decimals] = await Promise.all([
      contract.allowance(owner, spender).call(),
      contract.symbol().call(),
      contract.decimals().call()
    ]);
    const d = Number(decimals);
    if (!Number.isInteger(d) || d < 0 || d > 18) return res.status(502).json({ message: "Invalid token decimals." });
    return res.status(200).json({
      network: network === "testnet" ? "TRON_NILE_TESTNET" : "TRON_MAINNET",
      contractAddress, owner, spender, symbol: String(symbol), decimals: d,
      allowanceRaw: raw.toString(), allowance: formatToken(raw, d), verifiedOnChain: true
    });
  } catch {
    return res.status(502).json({ message: "Could not read allowance from the selected TRON network and token contract." });
  }
};
export const approve = async (req, res) => {
  try {
    const { owner, spender, contractAddress, amount, network = "mainnet" } = req.body || {};
    const selectedNetwork = String(network).toLowerCase();
    if (!["mainnet", "testnet"].includes(selectedNetwork)) return res.status(400).json({ message: "network must be mainnet or testnet." });
    const fullHost = selectedNetwork === "testnet"
      ? (process.env.TRON_TESTNET_FULL_HOST || "https://nile.trongrid.io")
      : (process.env.TRON_FULL_HOST || "https://api.trongrid.io");
    const tronWeb = new TronWeb({ fullHost });
    if (![owner, spender, contractAddress].every(v => typeof v === "string" && tronWeb.isAddress(v))) {
      return res.status(400).json({ message: "Valid owner, spender and TRC-20 contract addresses are required." });
    }
    if (typeof amount !== "string" || !/^(?:0|[1-9]\d{0,17})(?:\.\d{1,18})?$/.test(amount)) {
      return res.status(400).json({ message: "Enter a valid non-negative approval amount." });
    }
    const contract = await tronWeb.contract().at(contractAddress);
    const decimals = Number(await contract.decimals().call());
    if (!Number.isInteger(decimals) || decimals < 0 || decimals > 18) return res.status(502).json({ message: "Invalid token decimals." });
    const parts = amount.split(".");
    if ((parts[1] || "").length > decimals) return res.status(400).json({ message: "Amount has too many decimal places." });
    const units = (BigInt(parts[0]) * (10n ** BigInt(decimals)) + BigInt((parts[1] || "").padEnd(decimals, "0") || "0")).toString();
    const built = await tronWeb.transactionBuilder.triggerSmartContract(
      contractAddress, "approve(address,uint256)",
      { feeLimit: 100000000, callValue: 0, shouldPollResponse: false },
      [{ type: "address", value: spender }, { type: "uint256", value: units }], owner
    );
    if (!built?.result?.result || !built.transaction) return res.status(502).json({ message: "Could not construct unsigned approval transaction." });
    return res.status(200).json({
      status: "UNSIGNED_TRANSACTION", network: selectedNetwork === "testnet" ? "TRON_NILE_TESTNET" : "TRON_MAINNET",
      contractAddress, owner, spender, amount, transaction: built.transaction,
      requiresWalletSignature: true, broadcast: false,
      warning: "Review the spender and allowance carefully in your wallet. Approval may let the spender move tokens up to this amount."
    });
  } catch {
    return res.status(502).json({ message: "Unable to prepare approval. Check that the selected contract implements the TRC-20 approve method." });
  }
};
export const transferFrom = async (_req, res) => res.status(403).json({ message: "Third-party transfers are disabled." });

export const inspectContract = async (req, res) => {
  try {
    const network = String(req.query.network || "mainnet").toLowerCase();
    if (!["mainnet", "testnet"].includes(network)) return res.status(400).json({ message: "network must be mainnet or testnet." });
    const fullHost = network === "testnet" ? (process.env.TRON_TESTNET_FULL_HOST || "https://nile.trongrid.io") : (process.env.TRON_FULL_HOST || "https://api.trongrid.io");
    const tronWeb = new TronWeb({ fullHost });
    const contractAddress = req.query.contractAddress;
    if (typeof contractAddress !== "string" || !tronWeb.isAddress(contractAddress)) return res.status(400).json({ message: "Enter a valid TRON contract address." });
    const deployed = await tronWeb.trx.getContract(contractAddress);
    // getContractInfo can expose node-computed code_hash and deployment metadata
    // that are not included consistently in getContract responses.
    const contractInfo = typeof tronWeb.trx.getContractInfo === "function"
      ? await tronWeb.trx.getContractInfo(contractAddress).catch(() => null)
      : null;
    const entries = deployed?.abi?.entrys || deployed?.abi?.entries || [];
    const functions = entries.filter((entry) => entry.type === "Function").map((entry) => ({
      name: entry.name,
      signature: entry.name + "(" + (entry.inputs || []).map((input) => input.type).join(",") + ")",
      stateMutability: entry.stateMutability || (entry.constant ? "view" : "nonpayable"),
      constant: Boolean(entry.constant)
    }));
    const mintFunction = functions.find((fn) => fn.signature === "mint(address,uint256)");
    const token = {};
    try {
      const instance = await tronWeb.contract(entries, contractAddress);
      const reads = await Promise.allSettled([instance.name().call(), instance.symbol().call(), instance.decimals().call(), instance.totalSupply().call()]);
      if (reads[0].status === "fulfilled") token.name = String(reads[0].value);
      if (reads[1].status === "fulfilled") token.symbol = String(reads[1].value);
      if (reads[2].status === "fulfilled") token.decimals = Number(reads[2].value);
      if (reads[3].status === "fulfilled") token.totalSupplyRaw = reads[3].value.toString();
    } catch (_) {}
    return res.status(200).json({
      network: network === "mainnet" ? "TRON_MAINNET" : "TRON_NILE_TESTNET",
      contractAddress,
      deployed: Boolean(contractInfo?.code_hash || contractInfo?.codeHash || deployed?.bytecode || deployed?.byte_code || deployed?.contract_address || deployed?.contractAddress),
      originAddress: contractInfo?.origin_address || deployed?.origin_address || deployed?.originAddress || null,
      contractName: contractInfo?.name || deployed?.name || null,
      runtimeBytecode: deployed?.bytecode || deployed?.byte_code || null,
      codeHash: contractInfo?.code_hash || contractInfo?.codeHash || deployed?.code_hash || deployed?.codeHash || null,
      codeHashSource: (contractInfo?.code_hash || contractInfo?.codeHash || deployed?.code_hash || deployed?.codeHash) ? "TRON_NODE" : "NOT_RETURNED_BY_NODE",
      token, mintFunction, functions,
      sourceComparison: {
        repositorySource: "token_dev/contracts/FlashUSDT.sol",
        expectedMintSignature: "mint(address,uint256)",
        sourceMintHasAuthorizationCheck: false,
        note: "Repository source exposes public mint without an owner/role check. ABI metadata cannot prove source equivalence or access-control modifiers."
      },
      broadcast: false
    });
  } catch (_) { return res.status(502).json({ message: "Could not inspect this contract on the selected TRON network." }); }
};

export const simulateMint = async (req, res) => {
  try {
    const { contractAddress, caller, recipient, amount, network = "mainnet" } = req.body || {};
    const selectedNetwork = String(network).toLowerCase();
    if (!["mainnet", "testnet"].includes(selectedNetwork)) return res.status(400).json({ message: "network must be mainnet or testnet." });
    const fullHost = selectedNetwork === "testnet" ? (process.env.TRON_TESTNET_FULL_HOST || "https://nile.trongrid.io") : (process.env.TRON_FULL_HOST || "https://api.trongrid.io");
    const tronWeb = new TronWeb({ fullHost });
    if (![contractAddress, caller, recipient].every((v) => typeof v === "string" && tronWeb.isAddress(v))) return res.status(400).json({ message: "Valid contract, caller and recipient TRON addresses are required." });
    if (typeof amount !== "string" || !/^(?:0|[1-9]\d{0,17})(?:\.\d{1,18})?$/.test(amount) || Number(amount) <= 0) return res.status(400).json({ message: "Enter a positive token amount." });
    const deployed = await tronWeb.trx.getContract(contractAddress);
    const entries = deployed?.abi?.entrys || deployed?.abi?.entries || [];
    const mintAbi = entries.find((entry) => entry.type === "Function" && entry.name === "mint" && (entry.inputs || []).map((input) => input.type).join(",") === "address,uint256");
    if (!mintAbi) return res.status(422).json({ message: "The deployed contract ABI does not expose mint(address,uint256).", broadcast: false });
    const metadata = await tronWeb.contract(entries, contractAddress);
    const decimals = Number(await metadata.decimals().call());
    if (!Number.isInteger(decimals) || decimals < 0 || decimals > 18) return res.status(422).json({ message: "The contract returned invalid token decimals.", broadcast: false });
    const parts = amount.split(".");
    if ((parts[1] || "").length > decimals) return res.status(400).json({ message: "Amount has more decimal places than this token supports." });
    const rawAmount = (BigInt(parts[0]) * (10n ** BigInt(decimals)) + BigInt((parts[1] || "").padEnd(decimals, "0") || "0")).toString();
    // This endpoint deliberately uses triggerConstantContract only. It never signs or broadcasts.
    const simulation = await tronWeb.transactionBuilder.triggerConstantContract(contractAddress, "mint(address,uint256)", {}, [
      { type: "address", value: recipient }, { type: "uint256", value: rawAmount }
    ], tronWeb.address.toHex(caller));
    const ret = simulation?.transaction?.ret || [];
    const contractRet = ret[0]?.contractRet || null;
    const failed = ret.some((item) => item?.ret === "FAILED" || (item?.contractRet && item.contractRet !== "SUCCESS"));
    const processed = simulation?.result?.result === true;
    const hasExecutionRecord = ret.length > 0;
    const succeeded = processed && hasExecutionRecord && !failed;
    return res.status(200).json({
      network: selectedNetwork === "mainnet" ? "TRON_MAINNET" : "TRON_NILE_TESTNET",
      contractAddress, caller, recipient, amount, decimals, rawAmount,
      simulationStatus: succeeded ? "SIMULATION_SUCCEEDED" : "SIMULATION_FAILED",
      contractRet, energyUsed: simulation?.energy_used ?? null,
      nodeProcessedRequest: processed, executionRecordPresent: hasExecutionRecord, stateChangesCommitted: false, broadcast: false,
      explanation: succeeded
        ? "The node simulated this mint call successfully for the supplied caller. No tokens were minted and no blockchain state was changed."
        : "The node did not confirm a successful mint simulation for the supplied caller. No transaction was broadcast and no blockchain state was changed."
    });
  } catch (_) {
    return res.status(502).json({ message: "Mint simulation could not be completed. No transaction was signed or broadcast.", broadcast: false, stateChangesCommitted: false });
  }
};
