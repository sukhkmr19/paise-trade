# Test map

Run the suite with `flutter test --exclude-tags golden`. Run the golden snapshots with `flutter test --tags golden`.

| Level | File | What it proves |
|---|---|---|
| Acceptance | `test/acceptance/spec_scenarios_test.dart` | One test per "Expected scenario" in the spec, driven through the real app. Covers restart restore, reorder binding, removal persisting, the same price shown in two lists, empty state, row → ticket, flash colours, fresh prices on return, stress, balance/held/quantity blocking, sell to zero, and all 10 stocks held. |
| Flow | `test/flows/ticket_flow_test.dart` | Ticket opens from a market row; a buy shows the receipt; the wallet changes by the exact amount in paise. |
| Flow | `test/flows/holdings_live_sort_test.dart` | P&L sort reorders live when a row crosses from loss to gain. |
| Flow | `test/flows/large_text_small_screen_test.dart` | Every screen and sheet at 320×568 with 1x/1.5x/2x text, with no overflow. |
| Flow | `test/flows/subscription_and_leak_test.dart` | Hidden tabs stop listening to the feed; opening and closing the ticket 30 times leaves no leaked listeners. |
| Unit | `test/money_test.dart`, `test/features/portfolio/portfolio_models_test.dart` | Paise arithmetic and formatting; average cost and P&L maths. |
| Unit | `test/order_validator_test.dart` | Zero, negative and out-of-range quantity; balance and held-quantity rules. |
| Unit | `test/feed_test.dart`, `test/feed_hardening_test.dart` | Frame batching; fixed timer cadence; no frames requested when nothing is watched; unknown symbols; `RandomWalk` properties; app lifecycle. |
| Data | `test/features/portfolio/portfolio_repository_test.dart`, `portfolio_robustness_test.dart` | Buy/sell rules; concurrent orders (no lost update); corrupt items skipped; range checks; BigInt cost on a huge partial sell. |
| Data | `test/features/watchlist/*` | CRUD and reorder; serialised writes; unique IDs; corrupt-entry recovery; defaults. |
| State | `test/features/portfolio/portfolio_cubits_test.dart`, `portfolio_state_test.dart` | 2 storage reads per trade; sorting keys and tie-break; typed errors; retry UI; dismissing the ticket mid-save; plurals. |
| Widget | `test/market_test.dart`, `test/ui_rebuild_test.dart`, `test/features/*/…_ui_test.dart`, `watchlist_page_test.dart` | A tick rebuilds only the price subtree; semantics labels; the ticket updates without `setState`; dialogs and picker; debug sheet. |
| Widget | `test/features/portfolio/summary_card_test.dart` | The summary equals the sum of the rows (total and today's P&L) after many ticks. |
| Design | `test/contrast_test.dart` | Every text colour reaches at least 4.5:1 (WCAG AA) on every surface. |
| Golden | `test/golden/screens_golden_test.dart` | Layout snapshots of every screen at 1x and 2x text. |
