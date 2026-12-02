# PaiseTrade

Flutter take-home: watchlists, live prices from a simulated feed, buy/sell orders, and holdings with P&L.

## Run

Requires Flutter stable with Dart 3.14 or later (`sdk: ^3.14.0` in `pubspec.yaml`). Built and tested on Flutter 3.50.0 stable.

```bash
git clone https://github.com/sukhkmr19/paise-trade.git
cd paise-trade
flutter pub get && flutter run
```

No backend, code generation step or environment file is needed. Tested on an Android phone and on macOS; iOS, web, Windows and Linux runners are included.

For smooth live prices, run in release mode: `flutter run --release`. Debug builds are slower.

Tests and static analysis:

```bash
flutter test
flutter analyze
```

CI (`.github/workflows/ci.yml`) runs `flutter analyze`, `flutter test` and a debug APK build on every push.

## For reviewers: start here

Every expected scenario in the brief has an automated test. `test/acceptance/spec_scenarios_test.dart` runs them against the real app widget tree, grouped as `Feature 1` to `Feature 4`. Current status: `flutter analyze` reports no issues and all 181 tests pass.

| Brief scenario | Where it lives | Test |
|---|---|---|
| Watchlists restored after restart | `features/watchlist/data/watchlist_repository_impl.dart` | spec: *restart restores saved watchlists* |
| Reorder keeps the right price on each row | rows keyed by symbol, each bound to that symbol's `ValueNotifier` | spec: *after a reorder each row still shows its own live price*, `watchlist_drag_test.dart` |
| A removed stock stops updating and stays gone after restart | `watchlist_cubit.dart` | spec: *a removed stock is gone, also after restart*, `subscription_and_leak_test.dart` |
| The same stock in two watchlists shows the same price | one notifier per symbol in `mock_price_feed.dart` | spec: *identical prices* |
| Empty states, and tapping a row opens the ticket | `app_empty_state.dart`, `watchlist_stock_list.dart` | spec, `ticket_flow_test.dart` |
| Only the changed cells rebuild | `live_value_builder.dart`, `flash_cell.dart` | `ui_rebuild_test.dart` |
| Stress: 20 ticks/s per stock (200/s overall) | updates batched once per frame | spec: *stress: 20 ticks/s per stock* |
| Prices are current after leaving and returning | listeners pause offscreen and read the latest value when they resume | spec, `subscription_and_leak_test.dart` |
| Insufficient balance, oversell, and fractional/zero/negative quantity are blocked | digits-only quantity field, then `trading/domain/order_validator.dart` | `order_validator_test.dart`, `ticket_cubit_test.dart` |
| Decimal math stays exact | `core/money.dart` (integer paise; a holding stores total cost, not a rounded average) | `money_test.dart`, `pnl_test.dart` |
| A holding is removed when its quantity reaches 0; holdings re-sort live on P&L | `portfolio_cubit.dart`, `holdings_order_controller.dart` | spec, `holdings_live_sort_test.dart` |
| The summary equals the sum of the rows | `valuation.dart`, `portfolio_summary_controller.dart` | `summary_card_test.dart` |

To check the stress case by hand: on the Market tab, open the tune icon, set the rate to 20 ticks/s per stock, and turn on the performance overlay.

## Is this over-engineered?

Parts of it may be, and on purpose. I treated the brief as if real money were moving, so I built in a few safeguards the brief did not ask for:

- **Rollback when a save fails, and serialized writes.** A trading app should never show an order that was not persisted.
- **Price listeners pause while hidden.** Without this, three tabs subscribed to a 200 ticks/s feed waste frames.
- **Profile & Wallet screen.** Without top-ups, the wallet runs dry after a few large buys. This screen lets me add funds and test with large quantities and crore-scale balances, which is where integer overflow and number formatting would break.
- **Localized strings, an Orders history page, realized P&L and Today's P&L in Zerodha's style.** These are product polish beyond the four features.

If the review values minimal scope, these are the parts to cut first. The Profile & Wallet screen and the Orders page live in their own folders and can be removed without touching the four features. Localized strings and the extra P&L lines are woven into the screens, so removing them means small edits in several files. Things I deliberately left out are listed under **Known limitations** below.

## How I built this

I built this with an AI coding agent. The `baseline` commit is its first working version. After that I directed the changes, reviewed them, and committed each one only after `flutter analyze` and the tests passed. The main changes were the feature-first structure, integer-paise money, per-symbol price notifiers batched once per frame, and the atomic store. I also cut parts that did not earn their place, such as simulated reconnects and golden tests. More on this in [docs/HOW_LLMS_WERE_USED.md](docs/HOW_LLMS_WERE_USED.md).

## UI references

Dense rows and watchlist tabs follow Zerodha Kite. The holdings summary card follows Groww.

## What you start with

- A wallet of ₹10,00,000, no holdings and no orders.
- 10 NSE large caps (RELIANCE, TCS, INFY, HDFCBANK, ICICIBANK, SBIN, ITC, LT, BHARTIARTL, AXISBANK) with fixed seed prices.
- Two watchlists: "Main Watchlist" and "Banking". If you delete all of them, the page offers to create a new one.
- The feed ticks each stock 2 times per second. The tune icon on the Market tab opens a debug sheet where you can set 1–20 ticks per second per stock, pause/resume the feed, turn on the performance overlay, or reset the feed.
- The **PT** avatar in the app bar opens your **Profile & Wallet** screen with wallet top-up presets (capped at ₹10,00,00,000.00), account reset, and feed simulation controls.

## Key decisions

- **Money is integer paise.** Prices, balances, costs and P&L are `int` paise, and formatting uses integer arithmetic. `double` is used only for display percentages, the feed's tick-rate carry, and the mock feed's random move, which is rounded to a whole 5-paise step before it becomes a price.
- **Prices stay out of Cubits.** The feed exposes one `ValueNotifier<Quote>` per symbol. Updates for watched symbols are batched and published once per frame, so a tick rebuilds only that symbol's cells. Price listeners pause whenever their tab is offscreen or covered by a modal sheet.
- **Cubits hold user-driven state** (watchlists, wallet, holdings, orders) over repository interfaces. `TicketCubit` listens to `PortfolioCubit`, so the ticket validates against the same wallet and holdings the app shows.
- **One atomic store.** Wallet, holdings and orders are saved as one JSON value under a single key. Writes run one at a time, so two quick orders cannot overwrite each other. If a save fails, the in-memory state is rolled back and the user sees an error. Once an order is saved, it is reported as placed even if the refresh after it fails, so it cannot be placed twice by mistake.
- **P&L.**
  - Overall P&L is (LTP − average cost) × qty.
  - Today's P&L is computed from cash flows: value now − value at previous close of the shares held at the start of the day − bought today + sold today. Carried shares are measured from the previous close, also when they are sold today, and shares bought today from their buy price.
  - Realized P&L is recorded on each sell order.
- **UI toolkit.** The app imports `package:material_ui`, the official Material package from [flutter/packages](https://github.com/flutter/packages/tree/main/packages/material_ui). `package:flutter/material.dart` carries `@Deprecated('...after v3.47.0...')` in the SDK (see `packages/flutter/lib/material.dart` in your Flutter install).

More detail: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md). AI use: [docs/HOW_LLMS_WERE_USED.md](docs/HOW_LLMS_WERE_USED.md).

## Known limitations

- Storage is SharedPreferences holding one JSON value, and every order rewrites it. A production app would use SQLite (for example drift) with transactions.
- No server: order checks and the price feed run on the device, as the brief asks (no real backend).
- Market orders only. There are no limit or stop-loss orders, and no order states such as OPEN, REJECTED or CANCELLED: every accepted order fills at once.
- An order fills at the feed's latest price, which can be one tick newer than the price on screen (up to one frame old).
- No market hours or after-market orders (AMO).
- Average cost is a weighted average. Indian brokers such as Zerodha use FIFO.
- Every stock moves in fixed 5-paise steps. On NSE, the tick size depends on the price.
- No stale-quote indicator or last-traded time.
- No sequence-gap detection or snapshot resync, because the feed is local.
- No brokerage, STT or other charges.
- The debug sheet is visible in release builds, so reviewers can stress the feed.
