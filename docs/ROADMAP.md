# Decisions and roadmap

## Built deliberately (what the spec rewards)

- Integer-paise money and an O(1) running portfolio total.
- One price feed that publishes once per frame. Rows on hidden tabs stop listening.
- Serialised, single-key atomic persistence that recovers from corrupt data.
- Tests at every level:
  - unit
  - widget
  - flow
  - acceptance: one test per spec scenario, run through the real app
  - large text: 320 px screen at 2x text
  - WCAG contrast
  - listener leaks
  - golden snapshots
- CI: format, strict analyze, tests with coverage, and a debug APK.

## Deliberately not built, and why

| Idea | Why not, for this assignment | When it would be right |
|---|---|---|
| A local WebSocket server feeding the app | The spec says "no real backend, mock feed". A server is extra moving parts a reviewer has to run and audit. The `MarketFeed` contract already isolates the source. | When there is a real broker feed. Add `SocketFeed` (snapshot + delta, sequence-gap resync, backoff) behind `MarketFeed`. |
| Tick generation in an isolate | 10 symbols at 200 ticks/s cost microseconds per frame on the main isolate. An isolate adds message copying and lifecycle code with no measurable gain. | When parsing heavy binary or JSON frames from a socket. |
| SQLite (drift) | drift needs codegen, which conflicts with "flutter pub get && flutter run, no extra setup". One atomic JSON value is correct and fast at this size. | Thousands of orders, or queries and pagination of history. |
| Encrypted storage, screenshot blocking, obfuscation | No credentials or PII are stored. Blocking screenshots would also break the required screen-recorded walkthrough. | When real accounts and tokens exist. Use keystore-backed encryption and FLAG_SECURE on sensitive screens. |
| go_router and deep links | Four tabs and two modal routes; the spec has no deep-link requirement. | Web or deep links from notifications. |
