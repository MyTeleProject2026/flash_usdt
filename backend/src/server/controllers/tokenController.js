// The previous token endpoints returned hardcoded balances and success messages
// while blockchain calls were commented out. They are intentionally disabled
// until a genuine, independently verified TRON contract integration is configured.

const disabled = (res) => res.status(501).json({
  status: "NOT_IMPLEMENTED",
  message: "This operation is disabled. No blockchain transaction was sent and no token balance was changed."
});

export const getBalance = async (_req, res) => disabled(res);
export const transfer = async (_req, res) => disabled(res);
export const mint = async (_req, res) => disabled(res);
export const burn = async (_req, res) => disabled(res);
export const getAllowance = async (_req, res) => disabled(res);
export const approve = async (_req, res) => disabled(res);
export const transferFrom = async (_req, res) => disabled(res);
