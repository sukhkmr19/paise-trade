import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:paise_trade/features/market/domain/market_feed.dart';
import 'package:paise_trade/features/portfolio/domain/holding.dart';
import 'package:paise_trade/features/portfolio/domain/valuation.dart';

/// Display order of holdings. Price-based sorts are re-evaluated every
/// [interval] and only notify when the order actually changes, so a row that
/// crosses from loss to gain moves without per-tick jitter.
class HoldingsOrderController extends ValueNotifier<List<Holding>> {
  HoldingsOrderController(
    this._feed, {
    this.interval = const Duration(milliseconds: 400),
  }) : super(const []);

  final MarketFeed _feed;
  final Duration interval;
  List<Holding> _holdings = const [];
  SortOption _option = SortOption.pnlDesc;
  bool _active = false;
  Timer? _timer;

  void update(List<Holding> holdings, SortOption option) {
    _holdings = holdings;
    _option = option;
    value = _compute();
    _syncTimer();
  }

  void setActive(bool active) {
    _active = active;
    if (active) _resortIfChanged();
    _syncTimer();
  }

  List<Holding> _compute() => sortHoldings(_holdings, _option, {
    for (final h in _holdings)
      h.symbol: markPaise(h, _feed.watch(h.symbol).value),
  });

  void _resortIfChanged() {
    final next = _compute();
    final prev = value;
    final changed =
        next.length != prev.length ||
        Iterable<int>.generate(next.length)
            .any((i) => next[i].symbol != prev[i].symbol);
    if (changed) value = next;
  }

  void _syncTimer() {
    final run =
        _active && _option != SortOption.symbolAsc && _holdings.length > 1;
    if (run && _timer == null) {
      _timer = Timer.periodic(interval, (_) => _resortIfChanged());
    } else if (!run) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
