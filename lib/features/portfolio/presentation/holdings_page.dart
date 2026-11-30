import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/app_card.dart';
import 'package:trading_app/core/widgets/app_empty_state.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/features/portfolio/presentation/aggregate_summary_card.dart';
import 'package:trading_app/features/portfolio/presentation/portfolio_cubit.dart';
import 'package:trading_app/features/trading/presentation/buy_sell_ticket_page.dart';

/// Screen displaying the user's active stock portfolio positions and overall P&L.
/// Uses common design tokens and reusable widgets ([AppCard], [AppEmptyState]).
class HoldingsPage extends StatelessWidget {
  const HoldingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.holdingsAndPortfolio,
          style: AppTypography.h2,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: l10n.refreshPortfolio,
            onPressed: () {
              context.read<PortfolioCubit>().loadPortfolio();
            },
          ),
        ],
      ),
      body: BlocBuilder<PortfolioCubit, PortfolioState>(
        builder: (context, state) {
          if (state.isLoading && state.holdings.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.holdings.isEmpty) {
            return AppEmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: l10n.noHoldingsYet,
              description: l10n.emptyHoldingsDescription,
            );
          }

          final holdings = state.holdings;
          final symbols = holdings.map((h) => h.symbol).toList();

          return AnimatedBuilder(
            // Rebuild sorted list when any held price ticks
            animation: Listenable.merge(
              symbols.map((s) => context.read<MarketFeed>().watch(s)).toList(),
            ),
            builder: (context, _) {
              final ltpMap = <String, int>{};
              for (final s in symbols) {
                ltpMap[s] = context.read<MarketFeed>().latest(s).ltpPaise;
              }

              final sortedHoldings = state.getSortedHoldings(ltpMap);

              return RefreshIndicator(
                onRefresh: () => context.read<PortfolioCubit>().loadPortfolio(),
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    // Aggregate Portfolio Summary Header
                    AggregateSummaryCard(holdings: holdings),
                    const SizedBox(height: 16),

                    // Sort Selector Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Positions (${sortedHoldings.length})',
                          style: AppTypography.h3,
                        ),
                        PopupMenuButton<SortOption>(
                          initialValue: state.sortOption,
                          onSelected: (option) {
                            context
                                .read<PortfolioCubit>()
                                .changeHoldingsSort(option);
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(color: AppColors.border),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.sort, size: 16),
                                const SizedBox(width: 4),
                                Text(
                                  _getSortOptionLabel(context, state.sortOption),
                                  style: AppTypography.bodySmall,
                                ),
                                const Icon(Icons.arrow_drop_down, size: 16),
                              ],
                            ),
                          ),
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: SortOption.pnlDesc,
                              child: Text(l10n.sortPnlDesc),
                            ),
                            PopupMenuItem(
                              value: SortOption.pnlAsc,
                              child: Text(l10n.sortPnlAsc),
                            ),
                            PopupMenuItem(
                              value: SortOption.symbolAsc,
                              child: Text(l10n.sortSymbolAsc),
                            ),
                            PopupMenuItem(
                              value: SortOption.valueDesc,
                              child: Text(l10n.sortValueDesc),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Positions List
                    ...sortedHoldings.map(
                      (holding) => _HoldingRowTile(
                        holding: holding,
                        onTap: () {
                          BuySellTicketPage.showAsModalSheet(
                            context,
                            symbol: holding.symbol,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _getSortOptionLabel(BuildContext context, SortOption option) {
    final l10n = context.l10n;
    switch (option) {
      case SortOption.pnlDesc:
        return l10n.sortPnlDesc;
      case SortOption.pnlAsc:
        return l10n.sortPnlAsc;
      case SortOption.symbolAsc:
        return l10n.sortSymbolAsc;
      case SortOption.valueDesc:
        return l10n.sortValueDesc;
    }
  }
}

/// Single holding position list row displaying live values and P&L.
class _HoldingRowTile extends StatelessWidget {
  final Holding holding;
  final VoidCallback onTap;

  const _HoldingRowTile({
    required this.holding,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return RepaintBoundary(
      child: ValueListenableBuilder<Quote>(
        valueListenable: context.read<MarketFeed>().watch(holding.symbol),
        builder: (context, quote, child) {
          final liveLtpPaise = quote.ltpPaise;
          final currentValuePaise = holding.currentValuePaise(liveLtpPaise);
          final pnlPaise = holding.unrealizedPnLPaise(liveLtpPaise);
          final pnlPercent = holding.unrealizedPnLPercent(liveLtpPaise);

          final isProfit = pnlPaise >= 0;
          final pnlColor = isProfit ? AppColors.gain : AppColors.loss;

          return AppCard(
            onTap: onTap,
            child: Column(
              children: [
                // Top Row: Symbol + Current Market Value
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      holding.symbol,
                      style: AppTypography.h2,
                    ),
                    Text(
                      PaiseMoney.fromPaise(currentValuePaise).format(),
                      style: AppTypography.tabular(AppTypography.h2),
                    ),
                  ],
                ),
                const SizedBox(height: 6),

                // Bottom Row: Qty & Avg Cost vs Live P&L
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${holding.quantity} Shares @ ${l10n.avgCost} ${PaiseMoney.fromPaise(holding.avgCostPaise).format()}',
                      style: AppTypography.bodySmall,
                    ),
                    Text(
                      '${isProfit ? '+' : ''}${PaiseMoney.fromPaise(pnlPaise).format()} (${pnlPercent.toStringAsFixed(2)}%)',
                      style: AppTypography.tabular(
                        AppTypography.h3.copyWith(color: pnlColor),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
