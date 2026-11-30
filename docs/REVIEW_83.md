# External review (83 points): status

Each point from the external architecture review was checked against the code before it was acted on.

Status values:
- **Fixed**: the defect was reproduced or confirmed, then fixed. A test was added where one is meaningful.
- **Disagree**: verified as not a defect, or deliberately out of scope. The reasoning is given.

`flutter analyze` (strict mode) reports 0 issues, and `flutter test` passes 125 tests.

## 1. Scalability, concurrency and storage

| # | Status | What was done | Test |
|---|---|---|---|
| 1 | Fixed | A single 50 ms cadence timer generates the required ticks, so there are 20 callbacks/s at any rate. | `feed_hardening_test` #1 |
| 2 | Disagree | The spec fixes 10 symbols and the prices must keep moving for all of them. A real `SocketFeed` would subscribe dynamically behind the existing `MarketFeed` contract. | n/a |
| 3 | Disagree | The spec mandates these 10 instruments. A remote instrument catalog is out of scope. | n/a |
| 4 | Fixed | `flush()` swaps two maps instead of copying one each frame. | #4 |
| 5 | Fixed | A frame is requested only when a pending symbol is being watched. | #5 |
| 6 | Disagree | A single key was chosen so that a trade is atomic. At 10k orders it is about 1 MB, which costs milliseconds. Real scale would use SQLite. | n/a |
| 7 | Fixed | One storage read per trade. | `portfolio_state_test` #8 |
| 8, 9 | Fixed | Added `getSnapshot()`. A trade now costs 2 reads instead of 6. | #8/#9 |
| 10 | Fixed | `SerialExecutor` mutex. The old code lost 19 of 20 concurrent orders; this was reproduced. | `portfolio_robustness_test` |
| 11 | Fixed | Concurrent `executeOrder` calls are serialised by the repository. | #11 |
| 12 | Fixed | Watchlist writes are serialised. | `watchlist_robustness_test` #12 |
| 13 | Fixed | New orders are inserted first. | covered by #8 |
| 14 | Fixed | Order IDs are time plus a sequence number, with one timestamp per order. | robustness (unique ids) |
| 15 | Fixed | Unique watchlist IDs. | #15 |
| 16 | Fixed | Orders list uses a lazy builder with keyed rows. | n/a |

## 2. Rendering and performance

| # | Status | What was done | Test |
|---|---|---|---|
| 17 | Fixed | A tick rebuilds only the price subtree of a row. | `ui_rebuild_test` #17 |
| 18 | Fixed | `FlashCell` allocates nothing per tick and honours reduce-motion. | n/a |
| 19 | Fixed | Hidden tabs run under `TickerMode(enabled: false)`. | n/a |
| 20 | Fixed | The holdings re-sort is skipped while the tab is hidden. | n/a |
| 21, 22 | Fixed | The summary card keeps a running total, updated in O(1) per tick, with listeners attached once. | `summary_card_test` |
| 23 | Fixed | One shared `NumberFormat`. | n/a |
| 24 | Fixed | Shared `DateFormat`. | n/a |
| 25, 26, 67 | Fixed | Unused `AppCurrencyText`, `AppCard`, `AppBadge` and `AppTextField` removed. | n/a |
| 27 | Fixed | Holdings list uses `findItemIndexCallback`. | n/a |
| 28 | Fixed | The watchlist row uses `QuoteTile`, which has a `RepaintBoundary`. | n/a |
| 29 | Fixed | The ticket listens to price and quantity through one Listenable; no `setState` per keystroke. | #29 |
| 30 | Fixed | The held quantity is computed once per build, over at most 10 holdings. | n/a |
| 31 | Fixed | Sort keys are precomputed, with a stable tie-break. | #31 |
| 32 | Fixed | Receipt no longer uses `IntrinsicHeight`. | large-text flow |
| 33 | Disagree | A fixed `itemExtent` breaks large-text accessibility because rows must grow. | #73 test |
| 34 | Fixed | Tick-rate slider applies on `onChangeEnd`. | n/a |

## 3. Functional and edge cases

| # | Status | What was done | Test |
|---|---|---|---|
| 35, 69, 72 | Fixed | Locale switcher removed: INR is the only currency, and the en_US/en_IN ARBs had drifted apart. One ARB remains. | n/a |
| 36 | Fixed | Unknown symbol gets an "unavailable" quote: no crash, valued at cost, orders blocked. | #36, summary test |
| 37 | Fixed | Picker shows live state and toggles add/remove. | `watchlist_page_test` #37 |
| 38, 39, 57 | Fixed | Name dialog owns and disposes its controller, awaits the cubit, and shows the error inline. | #39 |
| 40 | Fixed | Error state or banner with Retry on holdings, orders and watchlists. | #40 |
| 41, 42, 43 | Fixed | Corrupt items are skipped individually; an unknown order side is rejected. | robustness tests |
| 44 | Fixed | A failed save throws, so no confirmation is shown. | n/a |
| 45 | Fixed | Storage has no watchlist defaults; the repository owns them. | #45 |
| 46 | Fixed | `Order.maxQuantity` and `maxPricePaise` are enforced in both the validator and the repository. | #46 (2 tests) |
| 47, 66 | Fixed | One `signedRupees` / `ChangeText` used everywhere. | n/a |
| 48 | Disagree | Not a bug. `didUpdateWidget` recomputes the order whenever the holdings list instance changes (each load creates a new one). The re-sort only reorders, and rows read the current holding objects. | holdings live sort test |
| 49 | Fixed | If the sheet is dismissed mid-save, a snackbar is shown and no other route is popped. | #49 |
| 50 | Fixed | `dispose()` clears the singleton. | #50 |

## 4. Architecture and code quality

| # | Status | What was done |
|---|---|---|
| 51 | Disagree | `ValueListenable` was chosen deliberately so a cell listens to exactly one symbol. This is documented in `ARCHITECTURE.md`. |
| 52 | Fixed | `RandomWalk` was extracted as a pure, tested price model. |
| 53, 54 | Fixed | Duplicate FAB removed. The row's X button was removed; removal is by swipe with Undo. |
| 55, 56 | Fixed | Errors are typed (`WatchlistNameError`, `Object? error`) and mapped to l10n. |
| 58 | **Disagree** | `material_ui` is Flutter's **official** package. `package:flutter/material.dart` is deprecated since 3.47, and the analyzer says so. Migrated with the official `dart fix`. |
| 59 | Fixed | Removed `decimal` and `cupertino_icons`. |
| 60, 61, 64 | Fixed | No magic numbers; naming made consistent; motion values come from `AppMotion`. |
| 62, 63 | Fixed | All screens use the tokens; no raw `Colors.*` remain. |
| 65 | Fixed | `copyWith(clearError:)` is explicit. |
| 68 | Fixed | The contract no longer claims encryption. |

## 5. Localization, accessibility, responsive

| # | Status | What was done | Test |
|---|---|---|---|
| 70 | Fixed | All user-facing strings are in `app_en.arb`. | n/a |
| 71 | Fixed | ICU plurals for shares, orders and positions. | #71 |
| 73 | Fixed | Every screen tested at 320x568 with 1x, 1.5x and 2x text. The overflows this found were fixed. | `large_text_small_screen_test` |
| 74 | Fixed | Every text colour reaches at least 4.5:1 on every surface. | `contrast_test` (24 cases) |
| 75 | Fixed | One semantics label per quote row; tooltips on icon buttons. | #75 |
| 76 | Fixed | Debug sheet clears the gesture bar. | n/a |

## 6. Docs, tooling, release

| # | Status | What was done |
|---|---|---|
| 77 | Fixed | Docs describe the current code; the Loom link is still a placeholder for the user to fill in. |
| 78 | Fixed | Release signing reads `android/key.properties` (gitignored) and falls back to debug keys. App label is ApexTrader. |
| 79, 81 | Fixed | Strict analyzer settings plus async lints; detached futures are explicitly `unawaited`. |
| 80 | Fixed | Each test creates its own `PriceFeed`; added an app-lifecycle test. |
| 82 | Disagree | The spec needs no deep links, and `go_router` would add a dependency without any user-visible gain here. |
| 83 | Fixed | Picker respects the keyboard inset. |

## Second review round (6 findings, all fixed)

| Finding | Fix | Test |
|---|---|---|
| The performance-overlay switch did not visibly toggle | The sheet now keeps its own copy of the flag | `market_test` (switch toggles) |
| The debug sheet could overflow | It is now scrollable, and the title is `Expanded` | large-text flow now opens the debug sheet, picker and dialog |
| Watchlist tabs had a fixed 52 px height | The height now follows the text scale | large-text flow |
| Undo crashed if the watchlist had been deleted | The list lookup is guarded; Undo does nothing if the list is gone | `watchlist_page_test` (Undo after delete) |
| The Buy/Sell toggle had a fixed 44 px height | It now uses `minHeight` | large-text flow |
| Removed cost was computed on a full sell; `totalCost × qty` can exceed 2^63 | It is computed only on a partial sell, using `BigInt` | `portfolio_robustness_test` (huge partial sell) |

`flutter build apk --debug` was verified to succeed with the new signing configuration.
