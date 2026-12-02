import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:paise_trade/core/money.dart';
import 'package:paise_trade/core/theme/app_colors.dart';
import 'package:paise_trade/core/theme/app_spacing.dart';
import 'package:paise_trade/core/theme/app_typography.dart';
import 'package:paise_trade/core/widgets/market_widgets.dart';
import 'package:paise_trade/features/market/domain/market_feed.dart';
import 'package:paise_trade/features/portfolio/domain/holding.dart';
import 'package:paise_trade/features/portfolio/domain/order.dart';
import 'package:paise_trade/features/portfolio/presentation/portfolio_summary_controller.dart';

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

/// Wires a [PortfolioSummaryController] to the widget lifecycle; all the
/// arithmetic lives in the controller.
@visibleForTesting
class AggregateSummaryCardState extends State<AggregateSummaryCard> {
  late final PortfolioSummaryController _c = PortfolioSummaryController(
    context.read<MarketFeed>(),
    now: widget.now,
  )..update(widget.holdings, widget.orders);

  int get currentPaise => _c.current;
  int get investedPaise => _c.invested;
  int get dayPnlPaise => _c.dayPnl;
  int get realizedPnlPaise => _c.realized;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _c.setActive(TickerMode.valuesOf(context).enabled);
  }

  @override
  void didUpdateWidget(AggregateSummaryCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.holdings, widget.holdings) ||
        !identical(oldWidget.orders, widget.orders)) {
      _c.update(widget.holdings, widget.orders);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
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
          border: Border.all(color: AppColors.borderStrong),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Only the live figures update on price ticks; container, borders,
            // divider and static invested/cash stats remain untouched.
            RepaintBoundary(
              child: ListenableBuilder(
                listenable: _c,
                builder: (context, _) {
                  final pnl = _c.current - _c.invested;
                  final pct = _c.invested == 0
                      ? 0.0
                      : pnl * 100.0 / _c.invested;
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
                          PaiseMoney.fromPaise(_c.current).format(),
                          style: AppTypography.display,
                        ),
                      ),
                      const SizedBox(height: AppSpace.md),
                      _SummaryRow(
                        label: l10n.dayPnl,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_c.dayPnl != 0) ...[
                              DirectionArrow(
                                direction: _c.dayPnl,
                                color: AppColors.forSign(_c.dayPnl),
                                size: 9,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              signedRupees(_c.dayPnl),
                              style: AppTypography.numSmall.copyWith(
                                color: AppColors.forSign(_c.dayPnl),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpace.xs),
                      _SummaryRow(
                        label: l10n.totalPnL,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (pnl != 0) ...[
                              DirectionArrow(
                                direction: pnl,
                                color: AppColors.forSign(pnl),
                                size: 9,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Text(
                              signedRupees(pnl),
                              style: AppTypography.numSmall.copyWith(
                                color: AppColors.forSign(pnl),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: AppSpace.xs),
                            ChangePill(percent: pct, sign: pnl),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpace.xs),
                      _SummaryRow(
                        label: l10n.realizedPnl,
                        trailing: Text(
                          signedRupees(_c.realized),
                          style: AppTypography.numSmall.copyWith(
                            color: AppColors.forSign(_c.realized),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpace.md),
            const Divider(),
            const SizedBox(height: AppSpace.md),
            Row(
              children: [
                Expanded(
                  child: _Stat(
                    label: l10n.totalInvested,
                    value: PaiseMoney.fromPaise(_c.invested).format(),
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

class _SummaryRow extends StatelessWidget {
  final String label;
  final Widget trailing;
  const _SummaryRow({required this.label, required this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: AppTypography.bodySmall)),
        const SizedBox(width: AppSpace.sm),
        Flexible(
          flex: 2,
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: trailing,
            ),
          ),
        ),
      ],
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
