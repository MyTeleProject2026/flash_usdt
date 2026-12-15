# Simulation credit API

These records are an application-only demonstration ledger. They are not blockchain transactions, do not alter a wallet's balance, are not spendable, and must never be represented as genuine USDT.

## Required Render environment variables

- `MONGODB_URI`: MongoDB connection string.
- `JWT_SECRET`: long random secret used to sign account sessions.
- `FRONTEND_URL`: exact deployed frontend origin.
- `SIMULATION_CREDIT_ADMIN_TOKEN`: a long random owner-only token. Keep it only in Render's backend environment; never put it in Flutter source code or a public static site.
- `TRON_FULL_HOST`: optional; defaults to `https://api.trongrid.io`.

## Create a simulation credit

`POST /api/simulation-credits`

Headers:
`Authorization: Bearer <SIMULATION_CREDIT_ADMIN_TOKEN>`
`Content-Type: application/json`

Body:
```json
{
  "address": "T...",
  "amount": "25.00",
  "note": "Non-spendable application simulation"
}
```

The response returns a one-time claim code. Share it only with the intended recipient.

## Recipient lookup

`GET /api/simulation-credits/<claimCode>`

The response is always marked `SIMULATED — NOT ON-CHAIN USDT`, with `spendable: false` and `isOnChain: false`.

## Important

The API does not sign, broadcast, mint, transfer, or modify any TRON transaction. Genuine TRON USDT balances must be read from the official TRC-20 USDT contract and verified against confirmed on-chain transactions.
