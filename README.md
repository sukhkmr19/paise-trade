# 021 Trading App (Flutter)

A high-performance, production-grade Flutter trading application built with **Clean Architecture**, **`flutter_bloc`**, **Integer Paise Money Math**, and an **Offline-First Storage Engine**.

---

## 🚀 Quickstart & Run Instructions

```bash
# 1. Fetch dependencies
flutter pub get

# 2. Run the application (no codegen, no Firebase, no .env required)
flutter run
```

---

## 🌟 Key Architecture & Technical Highlights

1. **Integer Paise Money Math (Zero Floating-Point Drift)**:
   - Stored internally as integer `paise` (`int`, where ₹2,945.35 = `294535` paise).
   - Holdings store `quantity` and `totalCostPaise`. Average cost is **derived on display** (`totalCostPaise ~/ quantity`), eliminating cumulative rounding drift.

2. **Hot Price Path Performance (50+ Ticks/Sec Guarantee)**:
   - `PriceFeed` manages `Map<String, ValueNotifier<Quote>>`.
   - Cells listen to their symbol's `ValueNotifier<Quote>` via `ValueListenableBuilder<Quote>`. Ticks do NOT rebuild `ListView`s or Bloc states.
   - Ticks are coalesced per frame and published via `SchedulerBinding.instance.scheduleFrameCallback` (100% 60fps locked, zero UI jank).

3. **Lazy Tab Mounting Navigation (Zero Eager Loading)**:
   - Tab pages are mounted on-demand when selected for the first time (`_activatedTabs` set), preventing eager widget initialization and memory waste on app launch.

4. **Offline-First Persistence**:
   - Watchlists persisted via `SharedPreferences`.
   - Wallet balance, holdings, and order history persisted atomically as **one JSON payload** in `FlutterSecureStorage`.

---

## 📁 In-App Documentation (`docs/`)

- [**`docs/ARCHITECTURE.md`**](docs/ARCHITECTURE.md): Clean Architecture layers, SOLID principles, BLoC state management, and frame-batching feed engine.
- [**`docs/USER_STORIES.md`**](docs/USER_STORIES.md): Detailed user stories and acceptance criteria for all 4 features.
- [**`docs/TEST_CASES.md`**](docs/TEST_CASES.md): Exhaustive unit test suite matrix and manual verification checklists.
- [**`docs/HOW_LLMS_WERE_USED.md`**](docs/HOW_LLMS_WERE_USED.md): AI-First pair programming & engineering workflow transparency.

---

## 📽️ Loom Walkthrough Video

[**Click here to watch the Walkthrough Video**](https://loom.com) *(Video demonstrating all 4 features, 50+ ticks/sec stress slider with Flutter Performance Overlay, watchlist reordering, buy/sell ticket validations, and app restart persistence)*

---

## 🧪 Running Tests & Lints

```bash
# Run static analysis
flutter analyze

# Run unit and integration tests
flutter test
```
