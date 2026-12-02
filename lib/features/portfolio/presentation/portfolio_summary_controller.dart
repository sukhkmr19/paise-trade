import 'package:material_ui/material_ui.dart';
import 'package:paise_trade/features/market/domain/market_feed.dart';
import 'package:paise_trade/features/portfolio/domain/day_pnl.dart' as day;
import 'package:paise_trade/features/portfolio/domain/holding.dart';
import 'package:paise_trade/features/portfolio/domain/order.dart';
import 'package:paise_trade/features/portfolio/domain/valuation.dart';

/// Live portfolio totals. A tick adjusts them by qty x (new - old) in O(1)
/// instead of re-summing every holding, using the same [markPaise] rule as
/// the rows, so the summary always equals the sum of the rows.
class PortfolioSummaryController extends ChangeNotifier {
  PortfolioSummaryController(this._feed, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final MarketFeed _feed;
  final DateTime Function() _now;
  final Map<String, VoidCallback> _listeners = {};
  final Map<String, int> _mark = {};
  List<Holding> _holdings = const [];
  List<Order> _orders = const [];
  bool _active = false;

  int invested = 0;
  int current = 0;
  int dayPnl = 0;
  int realized = 0;

  /// New holdings/orders (after an order or a reload).
  void update(List<Holding> holdings, List<Order> orders) {
    _holdings = holdings;
    _orders = orders;
    if (_active) _restart();
  }

  /// Listen only while visible; becoming active recomputes from current prices.
  void setActive(bool active) {
    if (active == _active) return;
    _active = active;
    active ? _restart() : _detach();
  }

  void _restart() {
    _detach();
    _attach();
    notifyListeners();
  }

  void _attach() {
    final now = _now();
    final flows = day.todayFlows(_orders, now);
    invested = 0;
    current = 0;
    realized = Order.totalRealizedPaise(_orders);
    dayPnl = 0;
    final held = <String>{};
    for (final h in _holdings) {
      held.add(h.symbol);
      final q = _feed.watch(h.symbol).value;
      final mark = markPaise(h, q);
      invested += h.totalCostPaise;
      current += h.quantity * mark;
      _mark[h.symbol] = mark;
      if (q.isAvailable) {
        dayPnl += day.dayPnlPaise(
          heldQty: h.quantity,
          flow: flows[h.symbol] ?? day.TodayFlow.none,
          ltpPaise: mark,
          prevClosePaise: q.prevClosePaise,
        );
      }
      _listen(h, q.isAvailable);
    }
    // Symbols fully sold today: no row left, but they still made today's P&L.
    for (final e in flows.entries) {
      if (held.contains(e.key)) continue;
      final q = _feed.watch(e.key).value;
      dayPnl += q.isAvailable
          ? day.dayPnlPaise(
              heldQty: 0,
              flow: e.value,
              ltpPaise: q.ltpPaise,
              prevClosePaise: q.prevClosePaise,
            )
          : Order.totalRealizedPaise(
              _orders.where(
                (o) => o.symbol == e.key && o.side == OrderSide.sell,
              ),
            );
    }
  }

  void _listen(Holding h, bool wasAvailable) {
    final listenable = _feed.watch(h.symbol);
    void onTick() {
      final q = listenable.value;
      if (q.isAvailable != wasAvailable) {
        // A price appeared or vanished: recompute instead of adding a delta
        // measured from the at-cost fallback.
        _restart();
        return;
      }
      final next = markPaise(h, q);
      final prev = _mark[h.symbol]!;
      if (next == prev) return;
      _mark[h.symbol] = next;
      current += h.quantity * (next - prev);
      if (q.isAvailable) dayPnl += h.quantity * (next - prev);
      notifyListeners();
    }

    listenable.addListener(onTick);
    _listeners[h.symbol] = onTick;
  }

  void _detach() {
    _listeners.forEach((s, l) => _feed.watch(s).removeListener(l));
    _listeners.clear();
    _mark.clear();
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }
}
