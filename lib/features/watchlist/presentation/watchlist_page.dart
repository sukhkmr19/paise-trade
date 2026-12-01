import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/features/market/presentation/quote_tile.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/core/widgets/app_empty_state.dart';
import 'package:trading_app/core/widgets/error_banner.dart';
import 'package:trading_app/core/l10n/user_message.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';
import 'package:trading_app/features/watchlist/presentation/stock_picker_sheet.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_cubit.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_state.dart';

/// Screen for managing multiple watchlists, reordering stocks via drag-and-drop,
/// adding stocks via modal picker, and launching order tickets.
/// Built from design tokens and shared widgets.
class WatchlistPage extends StatelessWidget {
  final void Function(String symbol)? onTapStock;

  const WatchlistPage({super.key, this.onTapStock});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    // Own ScaffoldMessenger so the Undo SnackBar binds to this tab's Scaffold
    // and lifts the Add Stocks FAB above it instead of overlapping it.
    return ScaffoldMessenger(
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.watchlists),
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
            if (state.status == WatchlistStatus.loading &&
                state.watchlists.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }

            final cubit = context.read<WatchlistCubit>();
            if (state.watchlists.isEmpty &&
                state.status == WatchlistStatus.error) {
              return AppEmptyState.error(
                title: l10n.loadFailedTitle,
                description: userMessage(l10n, state.errorMessage),
                retryLabel: l10n.retry,
                onRetry: cubit.loadWatchlists,
              );
            }

            final activeWatchlist = state.activeWatchlist;
            if (activeWatchlist == null) {
              return AppEmptyState(
                icon: Icons.star_outline,
                title: l10n.noActiveWatchlist,
                description: l10n.createFirstWatchlist,
                actionLabel: l10n.createWatchlist,
                onActionPressed: () => _showCreateWatchlistDialog(context),
              );
            }

            return Column(
              children: [
                if (state.errorMessage != null)
                  ErrorBanner(
                    message: userMessage(l10n, state.errorMessage),
                    actionLabel: l10n.retry,
                    onAction: cubit.loadWatchlists,
                  ),
                // Watchlist selector tabs
                _buildWatchlistHeaderTabs(context, state),
                const Divider(height: 1, color: AppColors.border),
                // Stock list or empty state
                Expanded(
                  child: activeWatchlist.symbols.isEmpty
                      ? AppEmptyState(
                          icon: Icons.star_outline,
                          title: l10n.emptyWatchlist,
                          description: l10n.emptyWatchlistDescription,
                          actionLabel: l10n.addStocks,
                          onActionPressed: () => _showStockPicker(
                            context,
                            activeWatchlist.symbols,
                          ),
                        )
                      : ReorderableListView.builder(
                          padding: const EdgeInsets.only(bottom: 96),
                          buildDefaultDragHandles: false,
                          itemCount: activeWatchlist.symbols.length,
                          onReorderItem: (oldIndex, newIndex) {
                            unawaited(
                              context.read<WatchlistCubit>().reorderStocks(
                                activeWatchlist.id,
                                oldIndex,
                                newIndex,
                              ),
                            );
                          },
                          itemBuilder: (context, index) {
                            final symbol = activeWatchlist.symbols[index];
                            return Dismissible(
                              key: ValueKey('dismiss_$symbol'),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(
                                  right: AppSpace.xl,
                                ),
                                color: AppColors.lossSubtle,
                                child: Text(
                                  l10n.remove,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.loss,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              onDismissed: (_) => _removeWithUndo(
                                context,
                                activeWatchlist.id,
                                symbol,
                                index,
                              ),
                              child: DecoratedBox(
                                decoration: const BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(color: AppColors.border),
                                  ),
                                ),
                                child: WatchlistStockRowTile(
                                  key: ValueKey('stock_row_$symbol'),
                                  symbol: symbol,
                                  index: index,
                                  onTap: () => onTapStock?.call(symbol),
                                ),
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
            final activeSymbols = state.activeWatchlist?.symbols ?? const [];
            if (activeId == null || activeSymbols.isEmpty) {
              return const SizedBox.shrink();
            }

            return FloatingActionButton.extended(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              elevation: 0,
              key: const ValueKey('add_stocks_fab'),
              onPressed: () => _showStockPicker(context, activeSymbols),
              icon: const Icon(Icons.add),
              label: Text(l10n.addStocks),
            );
          },
        ),
      ),
    );
  }

  Widget _buildWatchlistHeaderTabs(BuildContext context, WatchlistState state) {
    final l10n = context.l10n;

    // Height follows the text scale so chips are never clipped.
    return Container(
      height: 16 + MediaQuery.textScalerOf(context).scale(36).clamp(36, 96),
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
            side: BorderSide(
              color: isSelected ? AppColors.textSecondary : AppColors.border,
            ),
            onSelected: (_) {
              context.read<WatchlistCubit>().selectWatchlist(watchlist.id);
            },
            avatar: isSelected
                ? PopupMenuButton<String>(
                    icon: const Icon(
                      Icons.more_vert,
                      size: 16,
                      color: AppColors.textPrimary,
                    ),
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
                              const Icon(
                                Icons.delete,
                                size: 16,
                                color: AppColors.loss,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                l10n.deleteWatchlist,
                                style: const TextStyle(color: AppColors.loss),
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

  /// Removes immediately (the swipe already happened) and offers undo,
  /// restoring the stock at its original position.
  Future<void> _removeWithUndo(
    BuildContext context,
    String watchlistId,
    String symbol,
    int index,
  ) async {
    final cubit = context.read<WatchlistCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    await cubit.removeStockFromWatchlist(watchlistId, symbol);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.stockRemoved(symbol)),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () async {
              // The list may have been deleted before Undo was tapped.
              final list = cubit.state.watchlists
                  .where((w) => w.id == watchlistId)
                  .firstOrNull;
              if (list == null) return;
              await cubit.addStockToWatchlist(watchlistId, symbol);
              final updated = cubit.state.watchlists
                  .where((w) => w.id == watchlistId)
                  .firstOrNull;
              if (updated == null) return;
              final currentIdx = updated.symbols.indexOf(symbol);
              if (currentIdx < 0) return;
              await cubit.reorderStocks(
                watchlistId,
                currentIdx,
                index.clamp(0, updated.symbols.length - 1),
              );
            },
          ),
        ),
      );
  }

  void _showStockPicker(BuildContext context, List<String> _) {
    final id = context.read<WatchlistCubit>().state.activeWatchlistId;
    if (id == null) return;
    unawaited(StockPickerSheet.show(context, watchlistId: id));
  }

  /// Create / rename share one dialog that owns (and disposes) its
  /// controller, awaits the cubit, shows the rejection inline and only
  /// closes on success.
  void _showCreateWatchlistDialog(BuildContext context) {
    final cubit = context.read<WatchlistCubit>();
    showDialog<void>(
      context: context,
      builder: (_) => WatchlistNameDialog(
        title: context.l10n.createWatchlist,
        actionLabel: context.l10n.create,
        inputKey: const ValueKey('create_watchlist_input'),
        submitKey: const ValueKey('submit_create_watchlist'),
        onSubmit: (name) async {
          final ok = await cubit.createWatchlist(name);
          return ok ? null : cubit.state.nameError;
        },
      ),
    );
  }

  void _showRenameWatchlistDialog(
    BuildContext context,
    String watchlistId,
    String currentName,
  ) {
    final cubit = context.read<WatchlistCubit>();
    showDialog<void>(
      context: context,
      builder: (_) => WatchlistNameDialog(
        title: context.l10n.renameWatchlist,
        actionLabel: context.l10n.save,
        initialName: currentName,
        onSubmit: (name) async {
          final ok = await cubit.renameWatchlist(watchlistId, name);
          return ok ? null : cubit.state.nameError;
        },
      ),
    );
  }

  void _confirmDeleteWatchlist(
    BuildContext context,
    String watchlistId,
    String name,
  ) {
    final l10n = context.l10n;

    unawaited(
      showDialog<void>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: Text('${l10n.deleteWatchlist}?'),
          content: Text(l10n.confirmDeleteWatchlist(name)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text(l10n.cancel),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.loss,
                foregroundColor: AppColors.onPrimary,
              ),
              onPressed: () {
                unawaited(
                  context.read<WatchlistCubit>().deleteWatchlist(watchlistId),
                );
                Navigator.pop(dialogCtx);
              },
              child: Text(l10n.delete),
            ),
          ],
        ),
      ),
    );
  }
}

/// Watchlist row: the shared live [QuoteTile] plus a drag handle.
/// Removal is by swipe (with undo), so the row stays uncluttered.
class WatchlistStockRowTile extends StatelessWidget {
  final String symbol;
  final int index;
  final VoidCallback onTap;

  const WatchlistStockRowTile({
    super.key,
    required this.symbol,
    required this.index,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return QuoteTile(
      symbol: symbol,
      showRange: false,
      flash: false,
      onTap: (_) => onTap(),
      trailing: ReorderableDragStartListener(
        index: index,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.xs),
          child: Icon(
            Icons.drag_indicator,
            size: 20,
            color: AppColors.textMuted,
            semanticLabel: context.l10n.reorder,
          ),
        ),
      ),
    );
  }
}

/// Name entry dialog for creating/renaming a watchlist.
class WatchlistNameDialog extends StatefulWidget {
  final String title;
  final String actionLabel;
  final String initialName;
  final Key? inputKey;
  final Key? submitKey;

  /// Returns null on success, or why the name was rejected.
  final Future<WatchlistNameError?> Function(String name) onSubmit;

  const WatchlistNameDialog({
    super.key,
    required this.title,
    required this.actionLabel,
    required this.onSubmit,
    this.initialName = '',
    this.inputKey,
    this.submitKey,
  });

  @override
  State<WatchlistNameDialog> createState() => _WatchlistNameDialogState();
}

class _WatchlistNameDialogState extends State<WatchlistNameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialName,
  );
  WatchlistNameError? _error;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);
    final error = await widget.onSubmit(_controller.text);
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _error = error;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final errorText = switch (_error) {
      WatchlistNameError.empty => l10n.watchlistNameEmpty,
      WatchlistNameError.duplicate => l10n.watchlistNameExists,
      null => null,
    };
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        key: widget.inputKey,
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _submit(),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        decoration: InputDecoration(
          hintText: l10n.watchlistNameHint,
          errorText: errorText,
          errorMaxLines: 2,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: widget.submitKey,
          onPressed: _busy ? null : _submit,
          child: Text(widget.actionLabel),
        ),
      ],
    );
  }
}
