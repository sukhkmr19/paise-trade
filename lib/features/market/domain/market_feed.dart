import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:trading_app/features/market/domain/quote.dart';

/// Single source of truth for live prices across the app.
///
/// Every screen (market, watchlists, ticket, holdings) reads prices only
/// through this contract, so two widgets can never disagree about a price.
/// `ValueListenable` is used (instead of a Stream) so each price cell can
/// listen to exactly one symbol and rebuild alone.
abstract interface class MarketFeed {
  /// Live quote for [symbol]; listeners fire at most once per frame.
  ValueListenable<Quote> watch(String symbol);

  /// Latest known quote, including ticks not yet published to the UI.
  /// Use this at order submission time.
  Quote latest(String symbol);
}

/// Debug-only controls of the simulated feed (tick rate, reset).
abstract interface class FeedSimulationControls {
  int get ticksPerSecPerStock;
  set ticksPerSecPerStock(int value);
  void reset();

  /// Diagnostics for the debug sheet.
  int get ticksGenerated;
  int get watchedSymbols;
}
