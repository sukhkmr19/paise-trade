import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/market/domain/quote.dart';

/// Simulated market data feed (random walk) implementing [MarketFeed].
class PriceFeed
    with WidgetsBindingObserver
    implements MarketFeed, FeedSimulationControls {
  static PriceFeed? _instance;

  static PriceFeed get instance => _instance ??= PriceFeed._internal();

  factory PriceFeed() => instance;

  final Map<String, ValueNotifier<Quote>> _quotes = {};
  final Map<String, Quote> _pending = {};
  final Random _random;

  Timer? _timer;
  int _ticksPerSecPerStock = 2;
  bool _isFrameScheduled = false;
  bool _isRunning = false;

  PriceFeed._internal({Random? random, bool autoStart = true})
    : _random = random ?? Random() {
    _initQuotes();
    if (autoStart) {
      start();
    }
    try {
      WidgetsBinding.instance.addObserver(this);
    } catch (_) {
      // In headless environments, WidgetsBinding may not be attached.
    }
  }

  /// Create a new PriceFeed instance for isolated testing or custom configuration.
  factory PriceFeed.custom({
    int ticksPerSecPerStock = 2,
    Random? random,
    bool autoStart = false,
  }) {
    final feed = PriceFeed._internal(random: random, autoStart: false);
    feed._ticksPerSecPerStock = ticksPerSecPerStock.clamp(1, 20);
    if (autoStart) {
      feed.start();
    }
    return feed;
  }

  void _initQuotes() {
    for (final symbol in AppConstants.symbols) {
      final seedPrice = AppConstants.initialSeedPricesPaise[symbol] ?? 100000;
      _quotes[symbol] = ValueNotifier<Quote>(
        Quote(
          symbol: symbol,
          ltpPaise: seedPrice,
          prevClosePaise: seedPrice,
          seq: 0,
          dir: 0,
          highPaise: seedPrice,
          lowPaise: seedPrice,
        ),
      );
    }
  }

  /// Resets all quotes to their initial seed prices and sequence 0.
  @override
  void reset() {
    _pending.clear();
    for (final symbol in AppConstants.symbols) {
      final seedPrice = AppConstants.initialSeedPricesPaise[symbol] ?? 100000;
      final quote = Quote(
        symbol: symbol,
        ltpPaise: seedPrice,
        prevClosePaise: seedPrice,
        seq: 0,
        dir: 0,
        highPaise: seedPrice,
        lowPaise: seedPrice,
      );
      _quotes[symbol]?.value = quote;
    }
  }

  @override
  int get ticksPerSecPerStock => _ticksPerSecPerStock;

  @override
  set ticksPerSecPerStock(int value) {
    final clamped = value.clamp(1, 20);
    if (_ticksPerSecPerStock != clamped) {
      _ticksPerSecPerStock = clamped;
      if (_isRunning) {
        _restartTimer();
      }
    }
  }

  bool get isRunning => _isRunning;

  /// Returns value listenable for symbol.
  @override
  ValueListenable<Quote> watch(String symbol) {
    final notifier = _quotes[symbol];
    if (notifier == null) {
      throw ArgumentError('Symbol $symbol not found in PriceFeed.');
    }
    return notifier;
  }

  /// Returns the latest quote for [symbol].
  @override
  Quote latest(String symbol) {
    if (_pending.containsKey(symbol)) {
      return _pending[symbol]!;
    }
    final notifier = _quotes[symbol];
    if (notifier == null) {
      throw ArgumentError('Symbol $symbol not found in PriceFeed.');
    }
    return notifier.value;
  }

  void start() {
    if (_isRunning) return;
    _isRunning = true;
    _startTimer();
  }

  void pause() {
    _stopTimer();
    _isRunning = false;
  }

  void resume() {
    if (!_isRunning) {
      start();
    }
  }

  void stop() => pause();

  void _startTimer() {
    _stopTimer();
    final symbols = AppConstants.symbols;
    if (symbols.isEmpty) return;

    final totalTicksPerSec = symbols.length * _ticksPerSecPerStock;
    final intervalUs = (1000000 / totalTicksPerSec).round();

    _timer = Timer.periodic(Duration(microseconds: intervalUs), (_) {
      // Random symbol per tick (not round-robin): a fixed order made the
      // flashes sweep down the list like a moving strip.
      generateNextTickForSymbol(symbols[_random.nextInt(symbols.length)]);
    });
  }

  void _restartTimer() {
    _startTimer();
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  /// Generates the next random-walk tick for [symbol].
  void generateNextTickForSymbol(String symbol) {
    final current = latest(symbol);

    // Random percent in range [-0.15%, +0.15%]
    final percentChange = (_random.nextDouble() * 0.30) - 0.15;
    final rawChangePaise = current.ltpPaise * (percentChange / 100.0);

    // Snap to 5-paise step
    int stepChange = (rawChangePaise / 5.0).round() * 5;

    int newLtp = current.ltpPaise + stepChange;
    // Price floor ₹1.00 = 100 paise
    if (newLtp < 100) {
      newLtp = 100;
    }

    final dir = newLtp > current.ltpPaise
        ? 1
        : (newLtp < current.ltpPaise ? -1 : 0);

    final currentHigh = current.effectiveHigh;
    final currentLow = current.effectiveLow;
    final newHigh = max(currentHigh, newLtp);
    final newLow = min(currentLow, newLtp);

    final newQuote = Quote(
      symbol: symbol,
      ltpPaise: newLtp,
      prevClosePaise: current.prevClosePaise,
      seq: current.seq + 1,
      dir: dir,
      highPaise: newHigh,
      lowPaise: newLow,
    );

    _onTickGenerated(newQuote);
  }

  void _onTickGenerated(Quote quote) {
    _pending[quote.symbol] = quote;
    _scheduleFrameFlush();
  }

  void _scheduleFrameFlush() {
    if (_isFrameScheduled) return;
    _isFrameScheduled = true;

    try {
      SchedulerBinding.instance.scheduleFrameCallback((_) {
        _isFrameScheduled = false;
        flush();
      });
    } catch (_) {
      _isFrameScheduled = false;
      flush();
    }
  }

  /// Flushes pending quotes into value notifiers once per frame.
  void flush() {
    if (_pending.isEmpty) return;
    final pendingCopy = Map<String, Quote>.from(_pending);
    _pending.clear();
    for (final entry in pendingCopy.entries) {
      final notifier = _quotes[entry.key];
      if (notifier != null) {
        notifier.value = entry.value;
      }
    }
  }

  /// Manually update a symbol's quote (useful for unit tests/mocking).
  void updateQuote(Quote quote) {
    _quotes[quote.symbol]?.value = quote;
  }

  bool _wasPausedByAppLifecycle = false;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      if (_isRunning) {
        _wasPausedByAppLifecycle = true;
        pause();
      }
    } else if (state == AppLifecycleState.resumed) {
      if (_wasPausedByAppLifecycle) {
        _wasPausedByAppLifecycle = false;
        resume();
      }
    }
  }

  void dispose() {
    pause();
    try {
      WidgetsBinding.instance.removeObserver(this);
    } catch (_) {}
    for (final notifier in _quotes.values) {
      notifier.dispose();
    }
    _quotes.clear();
    _pending.clear();
  }
}
