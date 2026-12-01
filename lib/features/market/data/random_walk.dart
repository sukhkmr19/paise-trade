import 'dart:math';

import 'package:trading_app/features/market/domain/quote.dart';

/// Pure price model: next quote from the previous one (no timers, no UI).
///
/// Random walk of +/-0.15% per tick, snapped to a fixed 5-paise step (simplification; NSE tick size depends on price),
/// floored at Rs 1. Tracks day high/low. Deterministic with a seeded [Random].
class RandomWalk {
  final Random _random;
  RandomWalk([Random? random]) : _random = random ?? Random();

  static const int tickSizePaise = 5;
  static const int floorPaise = 100;

  Quote next(Quote current) {
    final pct = (_random.nextDouble() * 0.30) - 0.15;
    final raw = current.ltpPaise * pct / 100.0;
    var ltp = current.ltpPaise + (raw / tickSizePaise).round() * tickSizePaise;
    if (ltp < floorPaise) ltp = floorPaise;
    return Quote(
      symbol: current.symbol,
      ltpPaise: ltp,
      prevClosePaise: current.prevClosePaise,
      seq: current.seq + 1,
      dir: ltp.compareTo(current.ltpPaise),
      highPaise: max(current.effectiveHigh, ltp),
      lowPaise: min(current.effectiveLow, ltp),
    );
  }

  /// Picks a random symbol (avoids the round-robin "sweeping" flash).
  String pick(List<String> symbols) => symbols[_random.nextInt(symbols.length)];
}
