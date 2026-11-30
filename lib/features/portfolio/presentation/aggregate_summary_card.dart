import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/market_widgets.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';

/// Portfolio summary: one focal number (current value) plus invested,
/// total P&L and free cash.
///
/// Sums exactly the same integer paise the rows display, so the total
/// always equals the sum of the rows. Listens on its own (rows do too), so
/// the list never rebuilds for a tick.
class AggregateSummaryCard extends StatelessWidget {
  final List<Holding> holdings;
  final int cashPaise;

  const AggregateSummaryCard({
    super.key,
    required this.holdings,
    required this.cashPaise,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final feed = context.read<MarketFeed>();

    return ListenableBuilder(
      listenable: Listenable.merge([
        for (final h in holdings) feed.watch(h.symbol),
      ]),
      builder: (context, _) {
        var invested = 0, current = 0;
        for (final h in holdings) {
          invested += h.totalCostPaise;
          current += h.currentValuePaise(feed.latest(h.symbol).ltpPaise);
        }
        final pnl = current - invested;
        final pct = invested == 0 ? 0.0 : pnl * 100.0 / invested;

        return Container(
          padding: const EdgeInsets.all(AppSpace.lg),
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.currentValue.toUpperCase(),
                style: AppTypography.overline,
              ),
              const SizedBox(height: AppSpace.xs),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  PaiseMoney.fromPaise(current).format(),
                  style: AppTypography.display,
                ),
              ),
              const SizedBox(height: AppSpace.xs),
              Row(
                children: [
                  Text(
                    signedRupees(pnl),
                    style: AppTypography.numSmall.copyWith(
                      color: AppColors.forSign(pnl),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(width: AppSpace.sm),
                  ChangePill(percent: pct, sign: pnl),
                  const SizedBox(width: AppSpace.sm),
                  Text(l10n.totalPnL, style: AppTypography.caption),
                ],
              ),
              const SizedBox(height: AppSpace.lg),
              const Divider(),
              const SizedBox(height: AppSpace.md),
              Row(
                children: [
                  Expanded(
                    child: _Stat(
                      label: l10n.totalInvested,
                      value: PaiseMoney.fromPaise(invested).format(),
                    ),
                  ),
                  Expanded(
                    child: _Stat(
                      label: 'Cash available',
                      value: PaiseMoney.fromPaise(cashPaise).format(),
                      alignEnd: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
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
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: AppTypography.num),
        ),
      ],
    );
  }
}
