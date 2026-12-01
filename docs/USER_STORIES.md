# User Stories & Feature Specifications

This document details the user stories and acceptance criteria for all 4 features of the **ApexTrader**.

---

## Feature 1: Watchlists (US-01)

- **US-1.1**: As a trader, I want to create, rename, and delete multiple watchlists so I can organize different groups of stocks.
  - *Acceptance Criteria*: Can create new watchlist with custom name; rename existing watchlist; delete watchlist. Non-empty and unique name validations enforced.
- **US-1.2**: As a trader, I want to add stocks from the 10 available stocks to a watchlist via a stock picker.
  - *Acceptance Criteria*: Stock picker modal displays all 10 stocks with search filter and checkmarks (`✓`) on already added stocks.
- **US-1.3**: As a trader, I want to reorder stocks within a watchlist via drag and drop.
  - *Acceptance Criteria*: Dragging a stock row in `ReorderableListView` preserves row key identity (`ValueKey(symbol)`) so live price ticks stay attached to the correct row.
- **US-1.4**: As a trader, I want to remove stocks from a watchlist.
  - *Acceptance Criteria*: Removing a stock stops listening to that stock's price (the row's listener is disposed) and updates saved watchlist state.
- **US-1.5**: As a trader, I want my watchlists to persist across app restarts.
  - *Acceptance Criteria*: Saved watchlists and stock orders are fully restored on app launch via `SharedPreferences`.
- **US-1.6**: As a trader, I want to tap any watchlist row to open a pre-filled Buy/Sell order ticket.
  - *Acceptance Criteria*: Tapping row opens Buy/Sell ticket pre-filled with selected stock symbol and live LTP.

---

## Feature 2: Live Prices Mimic (US-02)

- **US-2.1**: As a trader, I want to see a live market overview of all 10 stocks with LTP, Change, and Change %.
  - *Acceptance Criteria*: Overview displays all 10 stocks with real-time updating prices.
- **US-2.2**: As a trader, I want a visual color flash (Green for price up, Red for price down) on price updates.
  - *Acceptance Criteria*: `FlashCell` executes a smooth 260ms background color flash (green when `dir > 0`, red when `dir < 0`).
- **US-2.3**: As a trader, I want to adjust the tick feed rate via a debug settings sheet to test market volatility and UI performance.
  - *Acceptance Criteria*: Debug sheet slider adjusts tick rate from 1 to 20 ticks/sec/stock (10 to 200 ticks/sec overall). Includes Flutter Performance Overlay toggle.
- **US-2.4**: As a trader, I want the market feed to stay smooth under stress loads (5+ ticks/sec per stock).
  - *Acceptance Criteria*: Ticks are frame-batched and only the changed price cell rebuilds; verified at 200 ticks/s by the stress acceptance test.

---

## Feature 3: Buy/Sell Order Ticket & Wallet (US-03)

- **US-3.1**: As a trader, I want the order ticket pre-filled with the stock symbol and live LTP updating in real time.
  - *Acceptance Criteria*: Ticket header displays live updating LTP and projected total order value.
- **US-3.2**: As a trader, I want to select Buy or Sell side and enter quantity.
  - *Acceptance Criteria*: Segmented toggle switches side; quantity input accepts integer digits.
- **US-3.3**: As a trader, I want inline validation errors for invalid quantities or insufficient balance/holdings.
  - *Acceptance Criteria*:
    - Buy Side: Blocks submit if order value > available wallet balance.
    - Sell Side: Blocks submit if quantity > held quantity.
    - Quantity: Blocks submit if <= 0 or empty.
- **US-3.4**: As a trader, I want successful orders to deduct/credit wallet balance, create/update holdings, record order history, and show confirmation.
  - *Acceptance Criteria*: Executes order, persists wallet + holding + order as one JSON value in SharedPreferences, records order history log, and navigates to receipt confirmation page.

---

## Feature 4: Portfolio Holdings & P&L (US-04)

- **US-4.1**: As a trader, I want to view my current holdings with quantity, average cost, live LTP, current value, and P&L (₹ and %).
  - *Acceptance Criteria*: Displays all held stocks with real-time updating P&L and value metrics.
- **US-4.2**: As a trader, I want an aggregate summary card showing Total Invested, Current Portfolio Value, and Total P&L.
  - *Acceptance Criteria*: Summary header metrics equal the exact sum of individual row values at all times.
- **US-4.3**: As a trader, I want to sort my holdings by P&L, Symbol, or Current Value with dynamic live re-sorting.
  - *Acceptance Criteria*: Sort selector updates list order smoothly as prices tick.
- **US-4.4**: As a trader, selling all shares of a stock should automatically remove it from holdings.
  - *Acceptance Criteria*: Holding row is removed when quantity reaches zero.
- **US-4.5**: As a trader, tapping a holding row opens the pre-filled Buy/Sell ticket.
  - *Acceptance Criteria*: Tapping row opens Buy/Sell ticket pre-filled for that stock.
