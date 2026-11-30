# Trading App (Flutter)

Watchlists, a live market overview, a buy/sell ticket and holdings with live P&L,
driven by a simulated market-data feed. 10 NSE symbols, no backend.

## Run

```bash
flutter pub get && flutter run
```

No codegen, no Firebase, no `.env`. Tested on Flutter 3.50 (stable).

```bash
flutter analyze   # 0 issues
flutter test      # unit, widget and end-to-end flow tests
```

**Walkthrough video:** _add Loom link here_

## Key decisions

| Concern | Decision | Where |
|---|---|---|
| Money | Integer **paise** end to end; doubles only in the formatter. A holding stores `quantity` + `totalCostPaise`; average cost is derived, so repeated buys/sells cannot drift. Sell removes `totalCost * q ~/ qty`. | `core/money.dart`, `features/portfolio/domain/holding.dart`, `portfolio_repository_impl.dart` |
| Single price source | `MarketFeed` contract, one `ValueNotifier<Quote>` per symbol, injected via `RepositoryProvider`. Two watchlists with the same stock read the same notifier. | `features/market/domain/market_feed.dart` |
| Realtime under load | Ticks are coalesced per symbol and published **once per frame** (`scheduleFrameCallback`). Each price cell listens to its own symbol only, inside a `RepaintBoundary`. Tick rate 1-20 per stock/sec from the debug sheet, with a performance-overlay toggle. | `features/market/data/mock_price_feed.dart`, `quote_tile.dart`, `debug_sheet.dart` |
| Order price | Executed at `feed.latest(symbol)` at the instant of submit and re-validated with that price. | `buy_sell_ticket_page.dart` (`_submit`) |
| Validation | One domain `OrderValidator` (sealed `OrderRejection`) for inline errors and submit. Messages shown in rupees. | `features/trading/domain/order_validator.dart` |
| Holdings list | Rows listen to their own symbol; the list rebuilds only when the sort order changes (checked every 400 ms). Summary sums the same integers the rows show. | `holdings_page.dart`, `aggregate_summary_card.dart` |
| Persistence | SharedPreferences, versioned keys. Wallet + holdings + orders saved as **one** JSON value (no partial order); writes serialised by a mutex. Corrupt items are skipped individually. | `core/storage/local_store.dart` |
| Lifecycle | Feed pauses when the app is backgrounded and resumes on return; screens read current values when revisited. | `mock_price_feed.dart` |

## Expected scenarios -> where handled -> test

| Scenario | Handled in | Test |
|---|---|---|
| Watchlists restored after restart | `watchlist_repository_impl.dart` | `watchlist_repository_test.dart` |
| Reorder keeps the right price on the right row | `ValueKey(symbol)` rows | `watchlist_cubit_test.dart` |
| Same stock in two watchlists shows identical prices | one notifier per symbol | by design (`MarketFeed`) |
| Tapping a row opens a pre-filled ticket | providers above `MaterialApp` | `flows/ticket_flow_test.dart` |
| Only changed cells update; stress rate | per-symbol notifier + frame batching | `feed_test.dart` |
| Buy reduces wallet by exact qty x LTP; holding created | `portfolio_repository_impl.dart` | `flows/ticket_flow_test.dart` |
| Over-balance buy / over-held sell / 0, negative qty blocked | `OrderValidator` | `order_validator_test.dart` |
| Sell to zero removes the holding | `placeSellOrder` | `portfolio_repository_test.dart` |
| P&L sort reorders when a row crosses loss -> gain | `_HoldingsList` | `flows/holdings_live_sort_test.dart` |
| Paise math precise | `PaiseMoney`, `Holding` | `money_test.dart`, `portfolio_models_test.dart` |

## External review

All 83 points of an external architecture review are tracked in [docs/REVIEW_83.md](docs/REVIEW_83.md) (fixed with tests, or disagreed with reasons).

## Structure

See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Trade-offs / with more time

- Watchlist rows do not flash (only the market screen does), to keep dense lists calm.
- A real broker feed would add a `SocketFeed` implementing `MarketFeed` (one socket, dynamic subscriptions, snapshot + delta, backoff), with parsing in a long-lived isolate.
- Integration tests on a device (`integration_test`) and golden tests for the dense rows.

## How LLMs were used

See [docs/HOW_LLMS_WERE_USED.md](docs/HOW_LLMS_WERE_USED.md).
