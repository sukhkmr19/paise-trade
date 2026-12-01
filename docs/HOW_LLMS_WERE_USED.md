# How LLMs were used

I wrote this app with Claude Code as a coding agent. The agent wrote most of the code and made the commits, which is why they are authored by "Claude Code".

My part was choosing the design, reviewing what the agent produced, and deciding what stayed:

- **Money as integer paise.** The baseline used `double` rupees in places. I removed that, so every amount is now `int` paise and formatting is done with integer arithmetic.
- **Prices outside the Cubits.** I chose one `ValueNotifier` per symbol, with updates batched once per frame, so a tick rebuilds only that symbol's cells.
- **One store, written atomically.** Wallet, holdings and orders are saved together. Writes run one at a time, and a failed save rolls back the in-memory state.
- **What I cut.** A simulated network drop with reconnect backoff, golden tests and feed diagnostics added review surface without serving the brief, so I removed them.
- **Bugs caught in review:**
  - The day-range bar crashed on web, because `1 << 62` is 0 in JavaScript.
  - The ticket crashed with a missing provider.
  - Price flashes swept down the whole list instead of staying on the row that changed.
  - Two quick orders could overwrite each other's save.

Each change was committed only after `flutter analyze` and `flutter test` passed.
