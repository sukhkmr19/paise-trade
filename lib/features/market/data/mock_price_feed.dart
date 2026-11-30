import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/features/market/data/random_walk.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/market/domain/quote.dart';

/// [ValueNotifier] that can tell whether anyone is listening.
class _QuoteNotifier extends ValueNotifier<Quote> {
  _QuoteNotifier(super.value);
  int listeners = 0;
  bool get isObserved => hasListeners;

  @override
  void addListener(VoidCallback listener) {
    listeners++;
    super.addListener(listener);
  }

  @override
  void removeListener(VoidCallback listener) {
    listeners--;
    super.removeListener(listener);
  }
}

/// Simulated market data feed implementing [MarketFeed].
///
/// Responsibilities are split: price maths lives in [RandomWalk]; this
/// class only schedules ticks, batches them per frame and pauses with the
/// app lifecycle.
///
/// * Generation runs on a fixed 50 ms cadence and produces however many
///   ticks the configured rate requires, so timer callbacks stay at 20/s
///   no matter the rate or symbol count.
/// * Pending ticks are published once per frame, and a frame is only
///   requested when a pending symbol is actually being watched.
class PriceFeed
    with WidgetsBindingObserver
    implements MarketFeed, FeedSimulationControls, FeedDiagnostics {
  static const Duration cadence = Duration(milliseconds: 50);

  final Map<String, _QuoteNotifier> _quotes = {};
  Map<String, Quote> _pending = {};
  Map<String, Quote> _spare = {};
  final RandomWalk _walk;

  Timer? _timer;
  int _ticksPerSecPerStock = 2;
  double _carry = 0; // fractional ticks carried between timer fires
  bool _isFrameScheduled = false;
  bool _isRunning = false;
  bool _wasPausedByAppLifecycle = false;

  // Diagnostics, shown in the debug sheet (and asserted by tests).
  int _timerFires = 0;
  int _ticksGenerated = 0;

  /// Generator timer callbacks since creation (stays at 20/s at any rate).
  int get timerFires => _timerFires;

  @override
  int get ticksGenerated => _ticksGenerated;

  /// Widgets currently listening to [symbol].
  int listenerCount(String symbol) => _quotes[symbol]?.listeners ?? 0;

  final ValueNotifier<FeedConnection> _connection = ValueNotifier(
    FeedConnection.live,
  );
  Timer? _reconnectTimer;
  Duration _outage = Duration.zero;
  Duration _down = Duration.zero; // time spent reconnecting so far
  int _attempt = 0;
  int _reconnectAttempts = 0;

  @override
  ValueListenable<FeedConnection> get connection => _connection;

  @override
  int get reconnectAttempts => _reconnectAttempts;

  /// Backoff schedule: 250 ms, 500 ms, 1 s, 2 s, then 2 s.
  static Duration backoff(int attempt) =>
      Duration(milliseconds: 250 * (1 << attempt.clamp(0, 3)));

  @override
  void simulateDisconnect({Duration outage = const Duration(seconds: 3)}) {
    _timer?.cancel();
    _timer = null;
    _outage = outage;
    _down = Duration.zero;
    _attempt = 0;
    _connection.value = FeedConnection.reconnecting;
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    final wait = backoff(_attempt);
    _reconnectTimer = Timer(wait, () {
      _reconnectAttempts++;
      _attempt++;
      _down += wait;
      if (_down < _outage) {
        _scheduleReconnect(); // still down: back off and retry
        return;
      }
      // Reconnected: a real feed would request a fresh snapshot here.
      _connection.value = FeedConnection.live;
      if (_isRunning) _startTimer();
    });
  }

  @override
  int get watchedSymbols => _quotes.values.where((n) => n.isObserved).length;

  PriceFeed._internal({Random? random, bool autoStart = true})
    : _walk = RandomWalk(random) {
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
  factory PriceFeed({
    int ticksPerSecPerStock = 2,
    Random? random,
    bool autoStart = false,
  }) {
    final feed = PriceFeed._internal(random: random, autoStart: false);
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

  bool get isRunning => _isRunning;

  /// Unknown symbols (e.g. a delisted stock in old saved data) get a stable
  /// "unavailable" quote instead of throwing and crashing a screen (#36).
  _QuoteNotifier _notifierFor(String symbol) => _quotes.putIfAbsent(
    symbol,
    () => _QuoteNotifier(Quote.unavailable(symbol)),
  );

  @override
  ValueListenable<Quote> watch(String symbol) => _notifierFor(symbol);

  @override
  Quote latest(String symbol) => _pending[symbol] ?? _notifierFor(symbol).value;

  void start() {
    if (_isRunning) return;
    _isRunning = true;
    _startTimer();
  }

  void pause() {
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
  }

  void resume() => start();
  void stop() => pause();

  void _startTimer() {
    _timer?.cancel();
    if (_connection.value != FeedConnection.live) return; // wait for reconnect
    _carry = 0;
    _timer = Timer.periodic(cadence, (_) => _onCadence());
  }

  void _onCadence() {
    _timerFires++;
    final symbols = AppConstants.symbols;
    _carry +=
        symbols.length *
        _ticksPerSecPerStock *
        cadence.inMicroseconds /
        Duration.microsecondsPerSecond;
    final n = _carry.floor();
    _carry -= n;
    for (var i = 0; i < n; i++) {
      generateNextTickForSymbol(_walk.pick(symbols));
    }
  }

  /// Generates the next random-walk tick for [symbol] (pending until flush).
  void generateNextTickForSymbol(String symbol) {
    _ticksGenerated++;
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
  /// of allocating a copy every frame (#4).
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
      resume();
    }
  }

  void dispose() {
    pause();
    _reconnectTimer?.cancel();
    _connection.dispose();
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
