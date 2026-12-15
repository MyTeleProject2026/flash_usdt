# FUSDT simulation credits

These records are an application-only demonstration ledger. They are **not USDT**, are not blockchain transactions, do not alter any external wallet balance, and are not spendable or transferable. The display symbol is `FUSDT-SIM`. The `TRON_MAINNET_SIMULATION` label describes the address/network context only; it does not mean anything was sent to TRON Mainnet.

## Backend configuration

The existing backend requires:
- `DATABASE_URL`: existing Neon PostgreSQL connection string.
- `JWT_SECRET`: existing account-session signing secret.
- `FRONTEND_URL`: deployed frontend origin for CORS.
- `TRON_FULL_HOST`: optional address-validation node; defaults to TRON Mainnet public endpoint.

Do not put database credentials, JWT secrets, or owner tokens in Flutter source code or the public frontend.

## Create a simulation record

Authenticated endpoint:

`POST /api/simulation-credits`

Headers: `Authorization: Bearer <account JWT>`, `Content-Type: application/json`.

Body:
```json
{
  "address": "T...",
  "amount": "25.00",
  "note": "Non-spendable application simulation"
}
```

The API validates the TRON address and amount, stores `asset=FUSDT-SIM`, `network=TRON_MAINNET_SIMULATION`, `status=SIMULATED`, `spendable=false`, and `is_on_chain=false` in the existing Neon `simulation_credits` table. It returns a one-time random claim code. Share that code only with the intended recipient.

## Recipient verification

Public endpoint:

`GET /api/simulation-credits/<claimCode>`

A recipient can use the in-app Simulation screen to look up the claim code without signing in. The response is explicitly marked simulated and not on-chain. Records expire 24 hours after creation; expiration is computed from `created_at`, so no schema migration is required.

## Important boundaries

- This feature does not mint, transfer, sign, broadcast, or alter any TRON token.
- It does not change TronLink, Trust Wallet, Binance, or any independent wallet's token balance.
- It must not be presented as a real USDT deposit or as proof of funds.
- Genuine USDT balances must be read from the official TRC-20 USDT contract.
- Real test transfers must use a separately deployed test token on Nile, clearly labelled as a test asset.
