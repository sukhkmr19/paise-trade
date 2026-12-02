import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:paise_trade/core/constants.dart';
import 'package:paise_trade/features/market/data/random_walk.dart';
import 'package:paise_trade/features/market/domain/market_feed.dart';
import 'package:paise_trade/features/market/domain/quote.dart';

/// [ValueNotifier] that can tell whether anyone is listening.
class _QuoteNotifier extends ValueNotifier<Quote> {
  _QuoteNotifier(super.value);
  bool get isObserved => hasListeners;
}

/// Simulated feed: generates ticks every 50 ms and publishes them to
/// watchers at most once per frame.
class MockPriceFeed
    with WidgetsBindingObserver
    implements MarketFeed, FeedSimulationControls {
  static const Duration cadence = Duration(milliseconds: 50);

  final Map<String, _QuoteNotifier> _quotes = {};
  Map<String, Quote> _pending = {};
  Map<String, Quote> _spare = {};
  final RandomWalk _walk;
  final Random _picker;
  final List<String> _symbolBag = [];
  final List<String> _recentSymbols = [];
  int _bagCursor = 0;

  Timer? _timer;
  int _ticksPerSecPerStock = 2;
  double _carry = 0; // fractional ticks carried between timer fires
  bool _isFrameScheduled = false;
  bool _isRunning = false;
  bool _wasPausedByAppLifecycle = false;

  MockPriceFeed._internal({Random? random, bool autoStart = true})
    : _walk = RandomWalk(random),
      _picker = random ?? Random() {
    _seed();
    if (autoStart) start();
    try {
      WidgetsBinding.instance.addObserver(this);
    } on FlutterError {
      // Only when no binding exists (pure Dart use): nothing to observe.
    }
  }

  /// Creates a feed. One instance is created in `main` and injected; there
  /// is no global singleton.
  factory MockPriceFeed({
    int ticksPerSecPerStock = 2,
    Random? random,
    bool autoStart = false,
  }) {
    final feed = MockPriceFeed._internal(random: random, autoStart: false);
    feed._ticksPerSecPerStock = ticksPerSecPerStock.clamp(1, 20);
    if (autoStart) feed.start();
    return feed;
  }

  static Quote _seedQuote(String symbol) {
    final p = AppConstants.initialSeedPricesPaise[symbol] ?? 100000;
    return Quote(
      symbol: symbol,
      ltpPaise: p,
      prevClosePaise: p,
      seq: 0,
      highPaise: p,
      lowPaise: p,
    );
  }

  void _seed() {
    for (final s in AppConstants.symbols) {
      _quotes[s] = _QuoteNotifier(_seedQuote(s));
    }
  }

  @override
  void reset() {
    _pending.clear();
    _symbolBag.clear();
    _recentSymbols.clear();
    _bagCursor = 0;
    _carry = 0;
    for (final s in AppConstants.symbols) {
      _quotes[s]?.value = _seedQuote(s);
    }
  }

  @override
  int get ticksPerSecPerStock => _ticksPerSecPerStock;

  @override
  set ticksPerSecPerStock(int value) {
    final clamped = value.clamp(1, 20);
    if (_ticksPerSecPerStock == clamped) return;
    _ticksPerSecPerStock = clamped;
    if (_isRunning) _startTimer();
  }

  @override
  bool get isRunning => _isRunning;

  /// Unknown symbols (e.g. a delisted stock in old saved data) get a stable
  /// "unavailable" quote instead of throwing and crashing a screen.
  _QuoteNotifier _notifierFor(String symbol) => _quotes.putIfAbsent(
    symbol,
    () => _QuoteNotifier(Quote.unavailable(symbol)),
  );

  @override
  ValueListenable<Quote> watch(String symbol) => _notifierFor(symbol);

  @override
  Quote latest(String symbol) => _pending[symbol] ?? _notifierFor(symbol).value;

  @override
  void start() {
    if (_isRunning) return;
    _isRunning = true;
    _startTimer();
  }

  @override
  void pause() {
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
  }

  void _startTimer() {
    _timer?.cancel();
    _carry = 0;
    _timer = Timer.periodic(cadence, (_) => _onCadence());
  }

  /// Emits ticks across symbols in shuffled permutation cycles with a cooldown
  /// guard so individual stocks update smoothly without random 1s+ starvation
  /// or consecutive bursts while preserving non-sequential visual variety.
  String _nextSymbol(List<String> symbols) {
    if (symbols.isEmpty) return '';
    if (symbols.length == 1) return symbols.first;
    if (_bagCursor >= _symbolBag.length) {
      _refillSymbolBag(symbols);
    }
    final next = _symbolBag[_bagCursor++];
    final guard = symbols.length ~/ 3;
    if (guard > 0) {
      if (_recentSymbols.length >= guard) _recentSymbols.removeAt(0);
      _recentSymbols.add(next);
    }
    return next;
  }

  void _refillSymbolBag(List<String> symbols) {
    _symbolBag
      ..clear()
      ..addAll(symbols);
    _symbolBag.shuffle(_picker);
    final guard = symbols.length ~/ 3;
    for (var i = 0; i < guard && i < _symbolBag.length; i++) {
      if (_recentSymbols.contains(_symbolBag[i])) {
        final swapIdx = _symbolBag.indexWhere(
          (s) => !_recentSymbols.contains(s),
          guard,
        );
        if (swapIdx != -1) {
          final tmp = _symbolBag[i];
          _symbolBag[i] = _symbolBag[swapIdx];
          _symbolBag[swapIdx] = tmp;
        }
      }
    }
    _bagCursor = 0;
  }

  void _onCadence() {
    final symbols = AppConstants.symbols;
    _carry +=
        symbols.length *
        _ticksPerSecPerStock *
        cadence.inMicroseconds /
        Duration.microsecondsPerSecond;
    final n = _carry.floor();
    _carry -= n;
    for (var i = 0; i < n; i++) {
      generateNextTickForSymbol(_nextSymbol(symbols));
    }
  }

  /// Generates the next random-walk tick for [symbol] (pending until flush).
  void generateNextTickForSymbol(String symbol) {
    _pending[symbol] = _walk.next(latest(symbol));
    _scheduleFlush();
  }

  void _scheduleFlush() {
    if (_isFrameScheduled) return;
    final observed = _pending.keys.any((s) => _quotes[s]?.isObserved ?? false);
    if (!observed) {
      // Nobody is looking: publish immediately without requesting a frame.
      flush();
      return;
    }
    _isFrameScheduled = true;
    try {
      SchedulerBinding.instance.scheduleFrameCallback((_) {
        _isFrameScheduled = false;
        flush();
      });
    } on FlutterError {
      // No scheduler (pure Dart use): publish immediately.
      _isFrameScheduled = false;
      flush();
    }
  }

  /// Publishes pending quotes (latest per symbol). Reuses two maps instead
  /// of allocating a copy every frame.
  void flush() {
    if (_pending.isEmpty) return;
    final batch = _pending;
    _pending = _spare..clear();
    _spare = batch;
    for (final e in batch.entries) {
      _quotes[e.key]?.value = e.value;
    }
    batch.clear();
  }

  /// Directly sets a quote (tests / debugging).
  void updateQuote(Quote quote) => _notifierFor(quote.symbol).value = quote;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      if (_isRunning) {
        _wasPausedByAppLifecycle = true;
        pause();
      }
    } else if (state == AppLifecycleState.resumed && _wasPausedByAppLifecycle) {
      _wasPausedByAppLifecycle = false;
      start();
    }
  }

  void dispose() {
    pause();
    try {
      WidgetsBinding.instance.removeObserver(this);
    } on FlutterError {
      // No binding was ever attached.
    }
    for (final n in _quotes.values) {
      n.dispose();
    }
    _quotes.clear();
    _pending.clear();
  }
}
