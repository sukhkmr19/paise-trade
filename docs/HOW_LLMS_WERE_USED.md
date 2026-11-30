# AI-First Engineering Workflow: How LLMs Were Used

In the development of the **021 Trading App**, LLMs were utilized as an **AI-first Pair Programming & System Architecture Co-Pilot** following a disciplined, multi-stage software engineering process rather than raw code generation.

---

## 1. Disciplined AI-First Software Engineering Stages

### Stage 1: Domain Analysis & Edge-Case Identification
- Analyzed assignment prompt requirements and edge cases (floating-point precision loss, 50+ ticks/sec UI jank, atomic storage persistence, drag reordering key binding).
- Designed `PaiseMoney` integer paise class and derived average cost algorithm (`totalCostPaise ~/ quantity`) to prevent cumulative rounding errors.

### Stage 2: Clean Architecture & SOLID Design
- Decomposed app into 3 Clean Architecture layers:
  - **Domain Layer**: Pure Dart entities and abstract repository contracts.
  - **Data Layer**: Local storage (`SharedPreferences`) and mock price feed engine.
  - **Presentation Layer**: Feature Cubits (`WatchlistCubit`, `PortfolioCubit`), `ValueNotifier` hot price path, and **Lazy Tab View Manager** (`_activatedTabs` set).
- Applied SOLID principles:
  - **SRP**: `main.dart` handles bootstrap; `app.dart` handles root config & MultiBlocProvider; `main_navigation_screen.dart` handles tab navigation & lazy tab mounting.

### Stage 3: Test-Driven Development (TDD) Specifications
- Wrote unit test specifications for integer paise money math, average cost derivation, partial sells, sell-to-zero removals, and margin validation before writing implementation details.

### Stage 4: Layered Quality Verification
- Every code change was validated against:
  1. `flutter analyze`: Enforcing 0 lints, 0 warnings, 0 errors.
  2. `flutter test`: All unit, widget and end-to-end flow tests passing.
  3. Manual scenario verification: Validating persistence across restarts, drag reorder key binding, and smooth scrolling at 50+ ticks/sec with the performance overlay on.

---

## 2. What review and verification caught (LLM output was not trusted blindly)

The first generated version passed its own 62 tests but had real defects that only
showed up when the full app flow was exercised. Each was fixed in its own commit:

| Defect in generated code | How it was found | Fix |
|---|---|---|
| Tapping a stock crashed the ticket (`ProviderNotFoundException`): providers lived inside `MaterialApp.home`, invisible to the modal route | new end-to-end widget test | providers moved above `MaterialApp` |
| Restart could show a stale portfolio: written to two stores, read from the one with a 100 ms write timeout | code review of `LocalStore` | single store, single key |
| Holdings rebuilt and re-sorted the whole list on every tick | code review against the spec | per-row listeners, throttled re-sort |
| Flash "strip" sweeping down the market list | running the app | random tick order, flash LTP cell only |
| Order executed at the price captured when the frame was built | code review | `feed.latest()` at submit + re-validation |
| Confirmation page overflowed on small screens | end-to-end test | scrollable layout |
| Docs described layers and classes that did not exist | review | restructured to real domain/data/presentation; docs rewritten |
