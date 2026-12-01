# How LLMs were used

I used an AI assistant for scaffolding and for reviewing code. The design decisions are mine: money as integer paise, a per-symbol notifier for each price with updates batched once per frame, and a single atomically written store for wallet, holdings and orders. Every change was checked with `flutter analyze` and the test suite before it went in.
