import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/market_widgets.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/portfolio/domain/day_pnl.dart' as day;
import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/presentation/mark_price.dart';

/// Portfolio summary: one focal number (current value) plus invested,
/// total P&L and free cash.
///
/// Sums exactly the same integer paise the rows display, so the total
/// always equals the sum of the rows. Listens on its own (rows do too), so
/// the list never rebuilds for a tick.
class AggregateSummaryCard extends StatefulWidget {
  final List<Holding> holdings;
  final int cashPaise;

  /// Order history: today's buys for day P&L, sells for realized P&L.
  final List<Order> orders;

  /// Clock for "today"; injectable for tests.
  final DateTime Function() now;

  const AggregateSummaryCard({
    super.key,
    required this.holdings,
    required this.cashPaise,
    this.orders = const [],
    this.now = DateTime.now,
  });

  @override
  State<AggregateSummaryCard> createState() => AggregateSummaryCardState();
}

/// Keeps a running total: a tick adjusts it by qty x (new - old) in O(1)
/// instead of re-summing every holding. Listeners are attached once
/// per holdings change, not on every build.
@visibleForTesting
class AggregateSummaryCardState extends State<AggregateSummaryCard> {
  final Map<String, VoidCallback> _listeners = {};
  final Map<String, int> _mark = {};
  final ValueNotifier<int> _liveRevision = ValueNotifier<int>(0);
  late MarketFeed _feed;
  int _invested = 0;
  int _current = 0;
  int _day = 0; // today's P&L (prev close for carried, buy price for today)
  int _realized = 0;

  int get currentPaise => _current;
  int get investedPaise => _invested;
  int get dayPnlPaise => _day;
  int get realizedPnlPaise => _realized;

  bool _attached = false;

  @override
  void initState() {
    super.initState();
    _feed = context.read<MarketFeed>();
  }

  /// Listens only while visible (hidden tab => detached, review: offstage
  /// listeners); re-attaching recomputes the total from current prices.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final active = TickerMode.valuesOf(context).enabled;
    if (active && !_attached) {
      _attach();
    } else if (!active && _attached) {
      _detach();
    }
  }

  @override
  void didUpdateWidget(AggregateSummaryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((!identical(oldWidget.holdings, widget.holdings) ||
            !identical(oldWidget.orders, widget.orders)) &&
        _attached) {
      _detach();
      _attach();
    }
  }

  @override
  void dispose() {
    _detach();
    _liveRevision.dispose();
    super.dispose();
  }

  void _attach() {
    _attached = true;
    _invested = 0;
    _current = 0;
    _day = 0;
    _realized = Order.totalRealizedPaise(widget.orders);
    final now = widget.now();
    final today = day.todayBuys(widget.orders, now);
    // Shares bought and sold today still count towards today's P&L.
    _day = day.todayRealizedPaise(widget.orders, now);
    for (final h in widget.holdings) {
      _invested += h.totalCostPaise;
      final mark = markPaise(h, _feed.latest(h.symbol));
      _mark[h.symbol] = mark;
      _current += h.quantity * mark;
      final q = _feed.latest(h.symbol);
      if (q.isAvailable) {
        _day += day.dayPnlPaise(
          h,
          today[h.symbol] ?? day.TodayBuys.none,
          mark,
          q.prevClosePaise,
        );
      }
      final listenable = _feed.watch(h.symbol);
      var wasAvailable = q.isAvailable;
      void onTick() {
        if (listenable.value.isAvailable != wasAvailable) {
          // Price appeared or vanished: recompute rather than add a delta
          // measured from the at-cost fallback.
          wasAvailable = listenable.value.isAvailable;
          _detach();
          _attach();
          _liveRevision.value++;
          return;
        }
        final next = markPaise(h, listenable.value);
        final prev = _mark[h.symbol]!;
        if (next == prev) return;
        _mark[h.symbol] = next;
        _current += h.quantity * (next - prev);
        // Day P&L is linear in ltp with slope = quantity.
        if (listenable.value.isAvailable) _day += h.quantity * (next - prev);
        _liveRevision.value++;
      }

      listenable.addListener(onTick);
      _listeners[h.symbol] = onTick;
    }
  }

  void _detach() {
    _attached = false;
    _listeners.forEach((s, l) => _feed.watch(s).removeListener(l));
    _listeners.clear();
    _mark.clear();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.all(AppSpace.lg),
        decoration: BoxDecoration(
          color: AppColors.cardSurface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Only the live figures update on price ticks; container, borders,
            // divider and static invested/cash stats remain untouched.
            RepaintBoundary(
              child: ValueListenableBuilder<int>(
                valueListenable: _liveRevision,
                builder: (context, _, _) {
                  final pnl = _current - _invested;
                  final pct = _invested == 0 ? 0.0 : pnl * 100.0 / _invested;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.currentValue.toUpperCase(),
                        style: AppTypography.overline,
                      ),
                      const SizedBox(height: AppSpace.xs),
                      ScaleDownIfTight(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          PaiseMoney.fromPaise(_current).format(),
                          style: AppTypography.display,
                        ),
                      ),
                      const SizedBox(height: AppSpace.xs),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpace.sm,
                        runSpacing: AppSpace.xs,
                        children: [
                          Text(
                            signedRupees(pnl),
                            style: AppTypography.numSmall.copyWith(
                              color: AppColors.forSign(pnl),
                              fontSize: 14,
                            ),
                          ),
                          ChangePill(percent: pct, sign: pnl),
                          Text(l10n.totalPnL, style: AppTypography.caption),
                        ],
                      ),
                      const SizedBox(height: AppSpace.xs),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpace.sm,
                        children: [
                          Text(
                            signedRupees(_day),
                            style: AppTypography.numSmall.copyWith(
                              color: AppColors.forSign(_day),
                            ),
                          ),
                          Text(l10n.dayPnl, style: AppTypography.caption),
                        ],
                      ),
                      const SizedBox(height: AppSpace.xs),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: AppSpace.sm,
                        children: [
                          Text(
                            signedRupees(_realized),
                            style: AppTypography.numSmall.copyWith(
                              color: AppColors.forSign(_realized),
                            ),
                          ),
                          Text(l10n.realizedPnl, style: AppTypography.caption),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpace.lg),
            const Divider(),
            const SizedBox(height: AppSpace.md),
            Row(
              children: [
                Expanded(
                  child: _Stat(
                    label: l10n.totalInvested,
                    value: PaiseMoney.fromPaise(_invested).format(),
                  ),
                ),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: _Stat(
                    label: l10n.cashAvailable,
                    value: PaiseMoney.fromPaise(widget.cashPaise).format(),
                    alignEnd: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  final bool alignEnd;
  const _Stat({
    required this.label,
    required this.value,
    this.alignEnd = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTypography.caption),
        const SizedBox(height: AppSpace.xxs),
        ScaleDownIfTight(child: Text(value, style: AppTypography.num)),
      ],
    );
  }
}
