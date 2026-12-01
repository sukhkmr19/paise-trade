# Trading app

Flutter take-home: watchlists, live prices from a simulated feed, buy/sell orders, and holdings with P&L.

Walkthrough video: [docs/walkthrough.mp4](docs/walkthrough.mp4)

## Run

Requires Flutter 3.47 or later (Dart 3.14). Built and tested on Flutter 3.50 stable.

```bash
flutter pub get && flutter run
flutter test
```

No backend, code generation step or environment file is needed.

## What you start with

- A wallet of ₹10,00,000, no holdings and no orders.
- 10 NSE large caps (RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT, BHARTIARTL, AXISBANK) with fixed seed prices.
- Two watchlists: "Main Watchlist" and "Banking".
- The feed ticks each stock 2 times per second. The tune icon on the Market tab opens a debug sheet where you can set 1–20 ticks per second per stock, turn on the performance overlay, or reset the feed.

## Key decisions

- **Money is integer paise.** Prices, balances, costs and P&L are `int` paise, and formatting uses integer arithmetic. The only `double` values are display-only percentages and the feed's tick-rate carry.
- **Prices stay out of Cubits.** The feed exposes one `ValueNotifier<Quote>` per symbol. Updates for watched symbols are batched and published once per frame, so a tick rebuilds only that symbol's cells. Price listeners pause when their tab is offscreen.
- **Cubits hold user-driven state** (watchlists, wallet, holdings, orders) over repository interfaces.
- **One atomic store.** Wallet, holdings and orders are saved as one JSON value under a single key. Writes run one at a time, so two quick orders cannot overwrite each other. If a save fails, the in-memory state is rolled back and the user sees an error.
- **P&L.**
  - Overall P&L is (LTP − average cost) × qty.
  - Today's P&L follows Zerodha's definition: carried shares are measured from the previous close, shares bought today from their buy price, and the realized P&L of today's sells is added.
  - Realized P&L is recorded on each sell order.
- **UI toolkit.** The app imports `package:material_ui`, the official Material package. `package:flutter/material.dart` is deprecated since Flutter 3.47.

More detail: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). AI use: [docs/HOW_LLMS_WERE_USED.md](docs/HOW_LLMS_WERE_USED.md).

## Known limitations

- Market orders only. There are no limit or stop-loss orders, and no order states such as OPEN, REJECTED or CANCELLED: every accepted order fills at once.
- An order fills at the feed's latest price, which can be one tick newer than the price on screen (up to one frame old).
- No market hours or after-market orders (AMO).
- Average cost is a weighted average. Indian brokers such as Zerodha use FIFO.
- Every stock moves in fixed 5-paise steps. On NSE, the tick size depends on the price.
- No stale-quote indicator or last-traded time.
- No sequence-gap detection or snapshot resync, because the feed is local.
- No brokerage, STT or other charges.
- The debug sheet is visible in release builds, so reviewers can stress the feed.
