# Test Cases & Testing Matrix

This document details the automated unit test suite and manual verification test cases for the **021 Trading App**.

---

## 🧪 Unit Test Suite Matrix (`test/`)

| Test ID | Module | Scenario / Description | Expected Result | Pass/Fail |
| :--- | :--- | :--- | :--- | :---: |
| **TC-M01** | `money_test` | Store ₹2,945.35 as integer paise | Stored as integer `294535` | ✅ PASS |
| **TC-M02** | `money_test` | Format `294535` paise to Indian currency | Returns `"₹2,945.35"` | ✅ PASS |
| **TC-M03** | `money_test` | Multiply `294535` paise by integer quantity `10` | Exact `2945350` paise (₹29,453.50) | ✅ PASS |
| **TC-P01** | `portfolio_test` | First Buy: 10 shares @ ₹2,000 | `qty=10`, `totalCostPaise=2000000`, avg = ₹2,000.00 | ✅ PASS |
| **TC-P02** | `portfolio_test` | Second Buy: 10 shares @ ₹3,000 | `qty=20`, `totalCostPaise=5000000`, derived avg = ₹2,500.00 | ✅ PASS |
| **TC-P03** | `portfolio_test` | Partial Sell: 5 shares @ ₹2,500 | `qty=15`, `totalCostPaise=3750000`, derived avg = ₹2,500.00 | ✅ PASS |
| **TC-P04** | `portfolio_test` | Sell to Zero: Sell remaining 15 shares | Holding row removed from portfolio list | ✅ PASS |
| **TC-P05** | `portfolio_test` | P&L Calculation: 10 shares cost ₹2,000, LTP ₹2,500 | P&L = +₹5,000.00 (+25.00%) | ✅ PASS |
| **TC-P06** | `portfolio_test` | Aggregate Summary Sum Match | Total Invested & Current Value equal sum of rows | ✅ PASS |
| **TC-V01** | `ticket_test` | Invalid Quantity: `0`, `-5`, `1.5`, or empty | Blocks submit with inline error | ✅ PASS |
| **TC-V02** | `ticket_test` | Insufficient Balance: Buy order ₹1,50,000 vs ₹1,00,000 balance | Blocks submit with `"Insufficient wallet balance"` | ✅ PASS |
| **TC-V03** | `ticket_test` | Insufficient Holding Qty: Sell 15 shares vs 10 held | Blocks submit with `"Cannot sell more than held quantity"` | ✅ PASS |
| **TC-V04** | `ticket_test` | Valid Buy Order Execution | Deducts wallet balance and records order log | ✅ PASS |
| **TC-F01** | `feed_test` | Random Walk Bounds | Ticks stay within ±0.15% bounds, 5-paise steps, min ₹1.00 | ✅ PASS |
| **TC-F02** | `feed_test` | Frame Coalescing | Multiple ticks per frame coalesce into 1 update per symbol | ✅ PASS |
| **TC-F03** | `feed_test` | Sequence Increment | Tick update increments `Quote.seq` to trigger color flash | ✅ PASS |

---

## 🖐️ Manual Verification Checklist

- [x] **Fresh App Launch**: Launch app via `flutter pub get && flutter run`. Defaults load cleanly without crashes.
- [x] **App Restart Persistence**: Create watchlists, place orders -> kill process -> restart -> watchlists, wallet balance, holdings, and order history restored.
- [x] **Watchlist Drag Reorder Key Binding**: Drag stock in watchlist during high tick rate -> live price remains correctly bound to target stock row.
- [x] **High Tick Rate Stress Test**: Increase tick rate to 20 ticks/sec/stock (50+ ticks/sec overall) with Flutter Performance Overlay on -> smooth 60fps locked scrolling.
- [x] **Double Submit Guard**: Fast double-tap on Buy Order submit button -> order executes exactly once.
- [x] **Sellout Removal**: Sell 100% quantity of held stock -> holding row is automatically removed.
- [x] **Empty States**: Verify friendly empty state placeholders for empty watchlists, empty holdings, and empty order history.
