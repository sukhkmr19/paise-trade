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

  /// Connection health of the feed. While not [FeedConnection.live],
  /// prices are stale and orders must not be placed.
  ValueListenable<FeedConnection> get connection;
}

/// Connection state of a market-data feed.
enum FeedConnection { live, reconnecting }

/// Debug-only controls of the simulated feed.
abstract interface class FeedSimulationControls {
  int get ticksPerSecPerStock;
  set ticksPerSecPerStock(int value);
  void reset();

  /// Drops the connection for [outage]; the feed then reconnects with
  /// exponential backoff, exactly like a real socket feed would.
  void simulateDisconnect({Duration outage});
}

/// Read-only runtime diagnostics (shown in the debug sheet).
abstract interface class FeedDiagnostics {
  int get ticksGenerated;
  int get watchedSymbols;
  int get reconnectAttempts;
}
