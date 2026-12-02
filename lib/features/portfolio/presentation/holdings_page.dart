import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:paise_trade/core/money.dart';
import 'package:paise_trade/core/theme/app_colors.dart';
import 'package:paise_trade/core/theme/app_typography.dart';
import 'package:paise_trade/core/widgets/market_widgets.dart';
import 'package:paise_trade/core/widgets/live_value_builder.dart';
import 'package:paise_trade/core/theme/app_spacing.dart';
import 'package:paise_trade/core/widgets/app_empty_state.dart';
import 'package:paise_trade/core/widgets/error_banner.dart';
import 'package:paise_trade/core/l10n/user_message.dart';
import 'package:paise_trade/features/market/domain/market_feed.dart';
import 'package:paise_trade/features/market/domain/quote.dart';
import 'package:paise_trade/features/market/presentation/flash_cell.dart';
import 'package:paise_trade/features/portfolio/domain/holding.dart';
import 'package:paise_trade/features/portfolio/presentation/aggregate_summary_card.dart';
import 'package:paise_trade/features/portfolio/domain/valuation.dart';
import 'package:paise_trade/features/portfolio/presentation/holdings_order_controller.dart';
import 'package:paise_trade/features/portfolio/presentation/portfolio_cubit.dart';
import 'package:paise_trade/features/profile/presentation/profile_page.dart';
import 'package:paise_trade/features/trading/presentation/buy_sell_ticket_page.dart';

/// Screen displaying the user's active stock portfolio positions and overall P&L.
/// Built from design tokens and shared widgets.
class HoldingsPage extends StatelessWidget {
  final VoidCallback? onOpenProfile;

  const HoldingsPage({super.key, this.onOpenProfile});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.holdingsAndPortfolio),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: l10n.refreshPortfolio,
            onPressed: () =>
                unawaited(context.read<PortfolioCubit>().loadPortfolio()),
          ),
          if (onOpenProfile != null)
            ProfileAvatarButton(onPressed: onOpenProfile!),
        ],
      ),
      body: BlocBuilder<PortfolioCubit, PortfolioState>(
        buildWhen: (prev, curr) =>
            prev.holdings != curr.holdings ||
            prev.sortOption != curr.sortOption ||
            prev.wallet.balancePaise != curr.wallet.balancePaise ||
            prev.hasError != curr.hasError ||
            (curr.holdings.isEmpty && prev.isLoading != curr.isLoading),
        builder: (context, state) {
          final retry = context.read<PortfolioCubit>().loadPortfolio;
          if (state.isLoading && state.holdings.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.holdings.isEmpty && state.hasError) {
            return AppEmptyState.error(
              title: l10n.loadFailedTitle,
              description: userMessage(l10n, state.error),
              retryLabel: l10n.retry,
              onRetry: retry,
            );
          }
          if (state.holdings.isEmpty) {
            return AppEmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: l10n.noHoldingsYet,
              description: l10n.emptyHoldingsDescription,
            );
          }
          return Column(
            children: [
              if (state.hasError)
                ErrorBanner(
                  message: userMessage(l10n, state.error),
                  actionLabel: l10n.retry,
                  onAction: retry,
                ),
              Expanded(child: _HoldingsList(state: state)),
            ],
          );
        },
      ),
    );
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
  late final HoldingsOrderController _ordered = HoldingsOrderController(
    context.read<MarketFeed>(),
  )..update(widget.state.holdings, widget.state.sortOption);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ordered.setActive(TickerMode.valuesOf(context).enabled);
  }

  @override
  void didUpdateWidget(_HoldingsList old) {
    super.didUpdateWidget(old);
    if (old.state.holdings != widget.state.holdings ||
        old.state.sortOption != widget.state.sortOption) {
      _ordered.update(widget.state.holdings, widget.state.sortOption);
    }
  }

  @override
  void dispose() {
    _ordered.dispose();
    super.dispose();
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
            padding: const EdgeInsets.fromLTRB(
              AppSpace.gutter,
              AppSpace.sm,
              AppSpace.gutter,
              AppSpace.md,
            ),
            sliver: SliverToBoxAdapter(
              child: AggregateSummaryCard(
                holdings: state.holdings,
                cashPaise: state.wallet.balancePaise,
                orders: state.orders,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
              child: Row(
                children: [
                  for (final (option, label) in [
                    (SortOption.pnlDesc, l10n.sortTopPnl),
                    (SortOption.pnlAsc, l10n.sortWorstPnl),
                    (SortOption.valueDesc, l10n.sortValue),
                    (SortOption.symbolAsc, l10n.sortName),
                  ]) ...[
                    ChoiceChip(
                      label: Text(label),
                      selected: state.sortOption == option,
                      side: BorderSide(
                        color: state.sortOption == option
                            ? AppColors.textPrimary
                            : AppColors.borderStrong,
                      ),
                      onSelected: (_) => context
                          .read<PortfolioCubit>()
                          .changeHoldingsSort(option),
                    ),
                    const SizedBox(width: AppSpace.sm),
                  ],
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: ListHeader(
              left: l10n.positionsCount(state.holdings.length),
              right: l10n.holdingsRight,
            ),
          ),
          // Live rank changes update ONLY this sliver, never rebuilding the
          // CustomScrollView, RefreshIndicator, summary card or sort chips.
          ValueListenableBuilder<List<Holding>>(
            valueListenable: _ordered,
            builder: (context, ordered, _) => SliverPadding(
              padding: const EdgeInsets.only(bottom: AppSpace.xl),
              sliver: SliverList.separated(
                // Keeps row state when the live sort moves rows.
                findItemIndexCallback: (key) {
                  final i = ordered.indexWhere(
                    (h) => key == ValueKey(h.symbol),
                  );
                  return i < 0 ? null : i;
                },
                separatorBuilder: (_, _) => const Divider(
                  indent: AppSpace.gutter,
                  endIndent: AppSpace.gutter,
                ),
                itemCount: ordered.length,
                itemBuilder: (context, i) {
                  final holding = ordered[i];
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
          ),
        ],
      ),
    );
  }
}

/// Holding row: symbol, qty x avg, LTP | current value, P&L (Rs and %).
/// Listens only to its own symbol.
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
    final compact = isCompactMetrics(context);
    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.gutter,
            vertical: AppSpace.md,
          ),
          child: LiveValueBuilder<Quote>(
            valueListenable: context.read<MarketFeed>().watch(holding.symbol),
            builder: (context, quote) {
              final ltp = markPaise(holding, quote);
              final pnl = holding.unrealizedPnLPaise(ltp);
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  if (!compact) ...[
                    StockEmblem(symbol: holding.symbol, size: 36),
                    const SizedBox(width: AppSpace.md),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(holding.symbol, style: AppTypography.h3),
                        const SizedBox(height: AppSpace.xxs),
                        Text(
                          context.l10n.qtyAvg(
                            context.l10n.sharesCount(holding.quantity),
                            PaiseMoney.fromPaise(holding.avgCostPaise).format(),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.numSmall,
                        ),
                        const SizedBox(height: AppSpace.xxs),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FlashDirectionArrow(
                              quote: quote,
                              size: 9,
                              padding: const EdgeInsets.only(
                                right: AppSpace.xs,
                              ),
                            ),
                            Flexible(
                              child: FlashHighlight(
                                quote: quote,
                                child: Text(
                                  context.l10n.ltpValue(
                                    PaiseMoney.fromPaise(ltp).format(),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.numSmall.copyWith(
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpace.md),
                  compactFlexibleRight(
                    context: context,
                    alignment: Alignment.topRight,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          PaiseMoney.fromPaise(holding.currentValuePaise(ltp))
                              .format(),
                          style: AppTypography.num,
                        ),
                        const SizedBox(height: AppSpace.xxs),
                        ChangeText(
                          changePaise: pnl,
                          changePercent: holding.unrealizedPnLPercent(ltp),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
