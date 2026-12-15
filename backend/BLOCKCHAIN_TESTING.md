# Blockchain testing and transfer boundaries

## Read-only balance verification

The authenticated endpoint supports:

- Mainnet: `GET /api/token/balance?network=mainnet&address=T...`
- Nile testnet: `GET /api/token/balance?network=testnet&address=T...`

Both require `Authorization: Bearer <account JWT>`.

Mainnet reads the official TRON USDT TRC-20 contract by default. Testnet requires `TRON_TESTNET_USDT_CONTRACT` to point to a test-only TRC-20 token contract deployed on Nile. There is no canonical, redeemable USDT balance on a testnet; the response is explicitly marked as testnet.

## Safe transfer model

The application must never create a displayed recipient wallet balance by writing to its own database. A real transfer is complete only when:

1. The sender wallet owner reviews the recipient, amount, network, and token contract.
2. The wallet owner signs the transaction in their own wallet (for example, TronLink).
3. The signed transaction is broadcast to the selected network.
4. The app waits for chain confirmation and verifies the transaction receipt and resulting token transfer event.
5. The recipient's balance is independently read from the token contract.

The backend does not store wallet private keys. The legacy transfer, mint, burn, approve, and transferFrom endpoints remain disabled until a wallet-owner signing and receipt-verification flow is implemented.

## Testnet

Deploy a clearly named test TRC-20 token on Nile using a test wallet and test TRX for fees. Configure its contract address as `TRON_TESTNET_USDT_CONTRACT`. Do not use the official mainnet USDT contract address against testnet or label test tokens as redeemable USDT.

## Mainnet

Mainnet transfers use genuine USDT only, from a wallet the sender controls, after explicit wallet confirmation. Never mint, simulate, or display app-created credits as a real external wallet balance.
