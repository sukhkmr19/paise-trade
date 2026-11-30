import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Card widget displaying aggregate portfolio performance summary metrics.
///
/// Computes and displays:
/// - **Total Invested**: Sum of [Holding.totalCostPaise] across all holdings.
/// - **Current Portfolio Value**: Sum of `holding.currentValuePaise(live LTP)`.
/// - **Total P&L (₹)**: `Current Portfolio Value - Total Invested`.
/// - **Total P&L (%)**: `(Total P&L / Total Invested) * 100`.
///
/// Subscribes to [PriceFeed] for all held symbols to maintain exact integer-paise precision
/// equality with the sum of individual row positions at all times.
class AggregateSummaryCard extends StatelessWidget {
  /// List of current portfolio stock holdings.
  final List<Holding> holdings;

  /// Creates an [AggregateSummaryCard] with [holdings].
  const AggregateSummaryCard({super.key, required this.holdings});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    if (holdings.isEmpty) {
      return Card(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(l10n.portfolio, style: AppTypography.h3),
              const SizedBox(height: 8),
              Text(
                l10n.emptyHoldingsDescription,
                style: AppTypography.bodyMedium,
              ),
            ],
          ),
        ),
      );
    }

    // Build list of symbols to watch
    final symbols = holdings.map((h) => h.symbol).toList();

    return AnimatedBuilder(
      // Rebuild whenever any held symbol's quote ticks
      animation: Listenable.merge(
        symbols.map((s) => context.read<MarketFeed>().watch(s)).toList(),
      ),
      builder: (context, _) {
        int totalInvestedPaise = 0;
        int currentMarketValuePaise = 0;

        for (final holding in holdings) {
          final quote = context.read<MarketFeed>().latest(holding.symbol);
          totalInvestedPaise += holding.totalCostPaise;
          currentMarketValuePaise += holding.currentValuePaise(quote.ltpPaise);
        }

        final totalPnLPaise = currentMarketValuePaise - totalInvestedPaise;
        final totalPnLPercent = totalInvestedPaise == 0
            ? 0.0
            : (totalPnLPaise * 100.0) / totalInvestedPaise;

        final isProfit = totalPnLPaise >= 0;
        final pnlColor = isProfit ? AppColors.gain : AppColors.loss;

        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                colors: [Colors.blue.shade900, Colors.indigo.shade800],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.portfolio.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 12),

                // Current Market Value
                Text(
                  PaiseMoney.fromPaise(currentMarketValuePaise).format(),
                  style: AppTypography.tabular(
                    const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.currentValue,
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
                const Divider(color: Colors.white24, height: 24),

                // Metrics Row: Invested vs Total P&L
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Total Invested
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.totalInvested,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          PaiseMoney.fromPaise(totalInvestedPaise).format(),
                          style: AppTypography.tabular(
                            const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),

                    // Total P&L
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          l10n.totalPnL,
                          style: const TextStyle(
                            color: Colors.white60,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: pnlColor.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${isProfit ? '+' : ''}${PaiseMoney.fromPaise(totalPnLPaise).format()} (${totalPnLPercent.toStringAsFixed(2)}%)',
                            style: AppTypography.tabular(
                              TextStyle(
                                color: isProfit
                                    ? Colors.greenAccent
                                    : Colors.redAccent,
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
