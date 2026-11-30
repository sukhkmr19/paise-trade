# System Architecture & Technical Specifications

This document outlines the architecture, design principles, data flow, financial precision rules, and state management mechanisms for the **021 Trading App**.

---

## 1. High-Level Clean Architecture Diagram

```
+-----------------------------------------------------------------------------------+
|                                PRESENTATION LAYER                                 |
|  [WatchlistScreen]   [MarketOverviewScreen]   [BuySellTicketScreen]   [HoldingsScreen]  |
|         |                      |                       |                     |    |
|         v                      v                       v                     v    |
|  (ReorderableList)     (PriceFlashWidget)      (Live Order Value)    (AggregatePnLCard) |
+-----------------------------------------------------------------------------------+
                                         |
                                         v
+-----------------------------------------------------------------------------------+
|                             STATE MANAGEMENT (BLOC / CUBIT)                        |
|   [WatchlistCubit]    [PortfolioCubit]     [MarketFeedCubit]    [BuySellTicketCubit]  |
+-----------------------------------------------------------------------------------+
                                         |
                                         v
+-----------------------------------------------------------------------------------+
|                                  DOMAIN LAYER                                     |
|   USE CASES: ManageWatchlistUseCase, GetMarketFeedUseCase, PlaceOrderUseCase, etc.|
|   ENTITIES: StockEntity, WatchlistEntity, HoldingEntity, OrderEntity, WalletEntity |
+-----------------------------------------------------------------------------------+
                                         |
                                         v
+-----------------------------------------------------------------------------------+
|                                   DATA LAYER                                      |
|   REPOSITORIES: MarketFeedRepoImpl, WatchlistRepoImpl, PortfolioRepoImpl          |
|   DATA SOURCES: PriceFeed Engine, SharedPreferences, SecureStorage (Encrypted)    |
+-----------------------------------------------------------------------------------+
```

---

## 2. SOLID Architectural Principles Applied

### 1. **Single Responsibility Principle (SRP)**
- **`main.dart`**: Responsible solely for Flutter bindings initialization, persistent storage bootstrapping, price feed startup, and `runApp`.
- **`app.dart`**: Responsible solely for `MaterialApp` configuration, theme definitions, and top-level `MultiBlocProvider` dependency injection.
- **`main_navigation_screen.dart`**: Responsible solely for bottom navigation and **lazy tab mounting**.
- **Data Models**: Domain models handle entity representation and math calculations (`PaiseMoney`, `HoldingModel` P&L computations).

### 2. **Open/Closed Principle (OCP)**
- **`PriceFeed`**: Open for subscribing new consumers via `ValueNotifier<Quote>` without modifying feed tick generation logic.
- **Repositories**: Abstract contracts (`WatchlistRepository`, `PortfolioRepository`) allow extending or swapping data sources without modifying domain logic or UI cubits.

### 3. **Liskov Substitution Principle (LSP)**
- `PortfolioRepositoryImpl` and `WatchlistRepositoryImpl` cleanly substitute their abstract repository interfaces throughout the app.

### 4. **Interface Segregation Principle (ISP)**
- Small, focused repository interfaces (`WatchlistRepository`, `PortfolioRepository`) provide only the methods required by their corresponding feature cubits.

### 5. **Dependency Inversion Principle (DIP)**
- Presentation layer Cubits depend on abstract repository interfaces, not concrete implementations or raw storage classes.

---

## 3. Financial Precision: Integer Paise Money Math

To prevent IEEE 754 floating-point drift (such as `0.1 + 0.2 = 0.30000000000000004`), floating-point `double` for currency is completely avoided:

- **Internal Currency Storage**: Stored as integer `paise` (`int`, where ₹2,945.35 = `294535` paise).
- **Derived Average Cost**: `HoldingModel` stores `quantity` and `totalCostPaise`. Average cost is **derived on display** (`totalCostPaise ~/ quantity`). This ensures that repeated buy and sell transactions never introduce cumulative rounding drift.
- **Exact P&L Formula**: `unrealizedPnLPaise = (quantity * liveLtpPaise) - totalCostPaise`.
- **Aggregate Summary**: Portfolio aggregate metrics equal the exact sum of individual row integers at any given millisecond.

---

## 4. Hot Price Path & Performance Optimization (50+ Ticks/Sec)

- **Dedicated Per-Symbol `ValueNotifier`**: `PriceFeed` maintains a `Map<String, ValueNotifier<Quote>>`.
- **Granular Rebuilds**: Row cells listen to their specific stock's `ValueNotifier<Quote>` via `ValueListenableBuilder<Quote>`. Ticks do NOT rebuild `ListView`s or Bloc states.
- **Frame Batching / Coalescing**: Ticks generated within a single frame are coalesced and published once per frame via `SchedulerBinding.instance.scheduleFrameCallback`.
- **GPU Render Isolation**: Each stock row is wrapped in a `RepaintBoundary`.

---

## 5. Offline-First Architecture & Persistence Safety

- **Local Storage**: Uses `SharedPreferences` for watchlists and `FlutterSecureStorage` for encrypted wallet balance, holdings, and order history.
- **Atomic Multi-Entity Save**: Wallet balance, holdings, and order history are persisted together as **one atomic JSON payload** (`v1_portfolio`) so a crash or abrupt exit never leaves a desynced wallet or unrecorded order.
- **Fallback Recovery**: All JSON parsing is wrapped in try/catch blocks; corrupt local storage falls back safely to default seed values without crashing the app.
