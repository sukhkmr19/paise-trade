import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/app_card.dart';
import 'package:trading_app/core/widgets/app_empty_state.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/watchlist/presentation/stock_picker_sheet.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_cubit.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_state.dart';

/// Screen for managing multiple watchlists, reordering stocks via drag-and-drop,
/// adding stocks via modal picker, and launching order tickets.
/// Uses common design tokens and reusable widgets ([AppCard], [AppEmptyState]).
class WatchlistPage extends StatelessWidget {
  final Function(String symbol)? onTapStock;

  const WatchlistPage({super.key, this.onTapStock});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.watchlists,
          style: AppTypography.h2,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: l10n.createWatchlist,
            onPressed: () => _showCreateWatchlistDialog(context),
          ),
        ],
      ),
      body: BlocBuilder<WatchlistCubit, WatchlistState>(
        builder: (context, state) {
          if (state.status == WatchlistStatus.loading && state.watchlists.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final activeWatchlist = state.activeWatchlist;
          if (activeWatchlist == null) {
            return Center(child: Text(l10n.noActiveWatchlist));
          }

          return Column(
            children: [
              // Watchlist selector tabs
              _buildWatchlistHeaderTabs(context, state),
              const Divider(height: 1, color: AppColors.border),
              // Stock list or empty state
              Expanded(
                child: activeWatchlist.symbols.isEmpty
                    ? AppEmptyState(
                        icon: Icons.star_outline,
                        title: l10n.emptyWatchlist,
                        description:
                            'Add your favorite stocks to track real-time price updates.',
                        actionLabel: l10n.addStocks,
                        onActionPressed: () =>
                            _showStockPicker(context, activeWatchlist.symbols),
                      )
                    : ReorderableListView.builder(
                        padding: const EdgeInsets.only(bottom: 80, top: 8),
                        itemCount: activeWatchlist.symbols.length,
                        onReorderItem: (oldIndex, newIndex) {
                          context.read<WatchlistCubit>().reorderStocks(
                                activeWatchlist.id,
                                oldIndex,
                                newIndex,
                              );
                        },
                        itemBuilder: (context, index) {
                          final symbol = activeWatchlist.symbols[index];
                          return Dismissible(
                            key: ValueKey('dismiss_$symbol'),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              color: AppColors.loss,
                              child: const Icon(
                                Icons.delete,
                                color: Colors.white,
                              ),
                            ),
                            onDismissed: (_) {
                              context
                                  .read<WatchlistCubit>()
                                  .removeStockFromWatchlist(
                                    activeWatchlist.id,
                                    symbol,
                                  );
                            },
                            child: WatchlistStockRowTile(
                              key: ValueKey('stock_row_$symbol'),
                              symbol: symbol,
                              onTap: () {
                                if (onTapStock != null) {
                                  onTapStock!(symbol);
                                }
                              },
                              onRemove: () {
                                context
                                    .read<WatchlistCubit>()
                                    .removeStockFromWatchlist(
                                      activeWatchlist.id,
                                      symbol,
                                    );
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: BlocBuilder<WatchlistCubit, WatchlistState>(
        builder: (context, state) {
          final activeId = state.activeWatchlistId;
          if (activeId == null) return const SizedBox.shrink();
          final activeSymbols = state.activeWatchlist?.symbols ?? [];

          return FloatingActionButton.extended(
            key: const ValueKey('add_stocks_fab'),
            onPressed: () => _showStockPicker(context, activeSymbols),
            icon: const Icon(Icons.add),
            label: Text(l10n.addStocks),
          );
        },
      ),
    );
  }

  Widget _buildWatchlistHeaderTabs(BuildContext context, WatchlistState state) {
    final l10n = context.l10n;

    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: state.watchlists.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          if (index == state.watchlists.length) {
            return ActionChip(
              key: const ValueKey('create_watchlist_chip'),
              avatar: const Icon(Icons.add, size: 16),
              label: Text(l10n.newList),
              onPressed: () => _showCreateWatchlistDialog(context),
            );
          }

          final watchlist = state.watchlists[index];
          final isSelected = watchlist.id == state.activeWatchlistId;

          return FilterChip(
            key: ValueKey('tab_${watchlist.id}'),
            selected: isSelected,
            label: Text(watchlist.name),
            selectedColor: AppColors.primary.withValues(alpha: 0.3),
            onSelected: (_) {
              context.read<WatchlistCubit>().selectWatchlist(watchlist.id);
            },
            avatar: isSelected
                ? PopupMenuButton<String>(
                    icon: const Icon(Icons.more_vert, size: 16),
                    padding: EdgeInsets.zero,
                    onSelected: (action) {
                      if (action == 'rename') {
                        _showRenameWatchlistDialog(
                          context,
                          watchlist.id,
                          watchlist.name,
                        );
                      } else if (action == 'delete') {
                        _confirmDeleteWatchlist(
                          context,
                          watchlist.id,
                          watchlist.name,
                        );
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'rename',
                        child: Row(
                          children: [
                            const Icon(Icons.edit, size: 16),
                            const SizedBox(width: 8),
                            Text(l10n.renameWatchlist),
                          ],
                        ),
                      ),
                      if (state.watchlists.length > 1)
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              const Icon(Icons.delete,
                                  size: 16, color: Colors.red),
                              const SizedBox(width: 8),
                              Text(
                                l10n.deleteWatchlist,
                                style: const TextStyle(color: Colors.red),
                              ),
                            ],
                          ),
                        ),
                    ],
                  )
                : null,
          );
        },
      ),
    );
  }

  void _showStockPicker(BuildContext context, List<String> currentSymbols) {
    final activeWatchlistId =
        context.read<WatchlistCubit>().state.activeWatchlistId;
    if (activeWatchlistId == null) return;

    StockPickerSheet.show(
      context,
      currentSymbols: currentSymbols,
      onStockToggled: (symbol) {
        context.read<WatchlistCubit>().addStockToWatchlist(
              activeWatchlistId,
              symbol,
            );
      },
    );
  }

  void _showCreateWatchlistDialog(BuildContext context) {
    final controller = TextEditingController();
    final l10n = context.l10n;

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(l10n.createWatchlist),
        content: TextField(
          key: const ValueKey('create_watchlist_input'),
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Enter watchlist name (e.g. Sector Leader)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            key: const ValueKey('submit_create_watchlist'),
            onPressed: () {
              final name = controller.text.trim();
              if (name.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.watchlistNameEmpty)),
                );
                return;
              }
              context.read<WatchlistCubit>().createWatchlist(name);
              Navigator.pop(dialogCtx);
            },
            child: Text(l10n.create),
          ),
        ],
      ),
    );
  }

  void _showRenameWatchlistDialog(
    BuildContext context,
    String watchlistId,
    String currentName,
  ) {
    final controller = TextEditingController(text: currentName);
    final l10n = context.l10n;

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(l10n.renameWatchlist),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Enter new watchlist name',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.watchlistNameEmpty)),
                );
                return;
              }
              context.read<WatchlistCubit>().renameWatchlist(watchlistId, name);
              Navigator.pop(dialogCtx);
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteWatchlist(
    BuildContext context,
    String watchlistId,
    String name,
  ) {
    final l10n = context.l10n;

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('${l10n.deleteWatchlist}?'),
        content: Text('Are you sure you want to delete "$name"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.loss,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              context.read<WatchlistCubit>().deleteWatchlist(watchlistId);
              Navigator.pop(dialogCtx);
            },
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
  }
}

/// Individual Stock Tile in Watchlist with Live Prices and Remove Action.
class WatchlistStockRowTile extends StatelessWidget {
  final String symbol;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const WatchlistStockRowTile({
    super.key,
    required this.symbol,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final fullName = AppConstants.stockFullNames[symbol] ?? symbol;

    return AppCard(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: ValueListenableBuilder<Quote>(
          valueListenable: context.read<MarketFeed>().watch(symbol),
          builder: (context, quote, _) {
            final isPositive = quote.changePaise > 0;
            final isNegative = quote.changePaise < 0;
            final signText = isPositive ? '+' : (isNegative ? '-' : '');

            final changeColor = isPositive
                ? AppColors.gain
                : (isNegative ? AppColors.loss : AppColors.textSecondary);

            return Row(
              children: [
                // Drag Reorder Handle
                const Icon(Icons.drag_handle, color: AppColors.textMuted),
                const SizedBox(width: 12),
                // Stock Symbol & Full Name
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        symbol,
                        style: AppTypography.h3,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        fullName,
                        style: AppTypography.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                // Live Price & Change %
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      PaiseMoney.fromPaise(quote.ltpPaise).format(),
                      style: AppTypography.tabular(
                        AppTypography.h3.copyWith(color: changeColor),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$signText${PaiseMoney.fromPaise(quote.changePaise.abs()).format()} (${quote.changePercent.abs().toStringAsFixed(2)}%)',
                      style: AppTypography.tabular(
                        AppTypography.bodySmall.copyWith(
                          color: changeColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  color: AppColors.textMuted,
                  onPressed: onRemove,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
