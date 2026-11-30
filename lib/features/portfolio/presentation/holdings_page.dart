import 'dart:async';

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
        title: Text(l10n.holdingsAndPortfolio, style: AppTypography.h2),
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

          return _HoldingsList(state: state);
        },
      ),
    );
  }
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

/// Holdings list that never rebuilds as a whole on a tick.
///
/// * Each row listens only to its own symbol (see [_HoldingRowTile]).
/// * Price-dependent sort orders (P&L, value) are re-evaluated every 400 ms,
///   and the list rebuilds only when the order actually changed - so a row
///   crossing from loss to gain moves, without per-tick jitter.
/// * The summary card listens on its own.
class _HoldingsList extends StatefulWidget {
  final PortfolioState state;
  const _HoldingsList({required this.state});

  @override
  State<_HoldingsList> createState() => _HoldingsListState();
}

class _HoldingsListState extends State<_HoldingsList> {
  static const _resortInterval = Duration(milliseconds: 400);
  Timer? _timer;
  List<Holding> _ordered = const [];

  @override
  void initState() {
    super.initState();
    _ordered = _computeOrder();
    _timer = Timer.periodic(_resortInterval, (_) => _resortIfChanged());
  }

  @override
  void didUpdateWidget(_HoldingsList old) {
    super.didUpdateWidget(old);
    if (old.state.holdings != widget.state.holdings ||
        old.state.sortOption != widget.state.sortOption) {
      _ordered = _computeOrder();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  List<Holding> _computeOrder() {
    final feed = context.read<MarketFeed>();
    final ltp = {
      for (final h in widget.state.holdings)
        h.symbol: feed.latest(h.symbol).ltpPaise,
    };
    return widget.state.getSortedHoldings(ltp);
  }

  void _resortIfChanged() {
    if (widget.state.sortOption == SortOption.symbolAsc) return;
    final next = _computeOrder();
    final changed =
        next.length != _ordered.length ||
        Iterable.generate(next.length)
            .any((i) => next[i].symbol != _ordered[i].symbol);
    if (changed && mounted) setState(() => _ordered = next);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final l10n = context.l10n;
    return RefreshIndicator(
      onRefresh: () => context.read<PortfolioCubit>().loadPortfolio(),
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            sliver: SliverToBoxAdapter(
              child: Column(
                children: [
                  AggregateSummaryCard(holdings: state.holdings),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Positions (${state.holdings.length})',
                        style: AppTypography.h3,
                      ),
                      PopupMenuButton<SortOption>(
                        initialValue: state.sortOption,
                        onSelected: (option) {
                          context.read<PortfolioCubit>().changeHoldingsSort(
                            option,
                          );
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
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            sliver: SliverList.builder(
              itemCount: _ordered.length,
              itemBuilder: (context, i) {
                final holding = _ordered[i];
                return _HoldingRowTile(
                  key: ValueKey(holding.symbol),
                  holding: holding,
                  onTap: () => BuySellTicketPage.showAsModalSheet(
                    context,
                    symbol: holding.symbol,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Single holding position list row displaying live values and P&L.
class _HoldingRowTile extends StatelessWidget {
  final Holding holding;
  final VoidCallback onTap;

  const _HoldingRowTile({
    super.key,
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
                    Text(holding.symbol, style: AppTypography.h2),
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
