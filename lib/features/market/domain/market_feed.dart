import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:trading_app/features/market/domain/quote.dart';

/// The one source of live prices. One listenable per symbol, so a price
/// cell rebuilds only for its own symbol.
abstract interface class MarketFeed {
  /// Live quote for [symbol]; listeners fire at most once per frame.
  ValueListenable<Quote> watch(String symbol);

  /// Latest known quote, including ticks not yet published to the UI.
  /// Use this at order submission time.
  Quote latest(String symbol);
}

/// Debug and simulation controls of the live price feed.
abstract interface class FeedSimulationControls {
  int get ticksPerSecPerStock;
  set ticksPerSecPerStock(int value);
  bool get isRunning;
  void start();
  void pause();
  void reset();
}
