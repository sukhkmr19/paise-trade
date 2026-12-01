# ApexTrader: Flutter trading app

Watchlists, live market prices, buy/sell orders and holdings with live P&L, all driven by a simulated NSE market-data feed for 10 stocks.

**Walkthrough video (36 s):** [docs/walkthrough.mp4](docs/walkthrough.mp4)

## Run

```bash
flutter pub get && flutter run          # no codegen, no backend, no .env
flutter analyze                         # strict mode, 0 issues
flutter test --exclude-tags golden      # 157 tests: unit, widget, flow, acceptance
```

The debug sheet (⚙ on Markets) lets you:
- set the tick rate (up to 200 ticks/s in total),
- toggle the performance overlay,
- **simulate a network drop**, to watch the reconnect indicator and backoff.

## Architecture decisions

- **Prices go through per-symbol `ValueNotifier`s, batched once per frame. No Stream, no Isolate.**
  - A tick rebuilds only that row's price cell.
  - At 200 ticks/s the UI does at most 10 tiny rebuilds per frame.
  - Rows on hidden tabs stop listening.
  - *Trade-off:* an Isolate would only add message copying for 10 mock symbols. It becomes worth it when a real socket's frames need heavy parsing. See [ROADMAP](docs/ROADMAP.md).
- **Money is integer paise end to end.**
  - A holding stores quantity and total cost. Average cost is derived from them, so it can never drift.
  - Order size is bounded, and very large partial sells use `BigInt`.
  - *Trade-off:* every display needs formatting, handled in pure integer arithmetic (`PaiseMoney.formatPaise`) to avoid per-tick `NumberFormat` allocations.
- **One atomic JSON value for wallet, holdings and orders; writes go through a mutex.**
  - Corrupt records are skipped and reported.
  - Concurrent orders cannot lose updates; this is tested.
  - *Trade-off:* no SQLite. drift needs codegen, which conflicts with "no extra setup", and this size does not need it.
- **The feed has a connection state.**
  - On a drop it reconnects with backoff (250 ms → 2 s). The UI shows "Reconnecting" and blocks orders until prices are live again.
  - Feature-first clean architecture: `domain` / `data` / `presentation` in each of `market`, `watchlist`, `trading` and `portfolio`.

## More

- [Architecture](docs/ARCHITECTURE.md)
- [Roadmap: what was deliberately not built](docs/ROADMAP.md)
- [Test map](docs/TEST_CASES.md)
- [How LLMs were used](docs/HOW_LLMS_WERE_USED.md)
