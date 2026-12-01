# Trading app

Flutter take-home: watchlists, live prices from a simulated feed, buy/sell orders and holdings with P&L.

Walkthrough video: [docs/walkthrough.mp4](docs/walkthrough.mp4)

## Run

```bash
flutter pub get && flutter run
flutter test
```

No backend, code generation or environment file is needed.

## Key decisions

- Money is stored as integer paise everywhere, so there is no floating-point rounding.
- One price feed exposes a `ValueNotifier` per symbol and publishes updates once per frame, so a tick rebuilds only that symbol's price cell.
- Wallet, holdings and orders are persisted as one JSON value under a single key, and writes are serialized so concurrent orders cannot lose updates.
- Cubits hold business state (watchlists, portfolio); prices stay outside them.

More detail: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md), [docs/HOW_LLMS_WERE_USED.md](docs/HOW_LLMS_WERE_USED.md).

## Known limitations

- Market orders only: no limit or stop-loss orders, and no order states such as OPEN, REJECTED or CANCELLED.
- No market hours or after-market orders (AMO).
- Average cost is a weighted average; Indian brokers such as Zerodha use FIFO.
- A fixed 5-paise tick is used for all prices; NSE uses ₹0.01 below ₹250.
- No stale-quote indicator or last-traded time.
- No sequence-gap detection or snapshot resync, since the feed is local.
- No brokerage, STT or other charges.
