import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:paise_trade/core/theme/app_colors.dart';
import 'package:paise_trade/core/theme/app_spacing.dart';
import 'package:paise_trade/core/theme/app_typography.dart';
import 'package:paise_trade/features/watchlist/domain/watchlist.dart';
import 'package:paise_trade/features/watchlist/presentation/watchlist_cubit.dart';
import 'package:paise_trade/features/watchlist/presentation/widgets/watchlist_stock_row_tile.dart';

/// Reorderable stock rows; swipe to remove with an Undo snackbar.
class WatchlistStockList extends StatelessWidget {
  final Watchlist watchlist;
  final void Function(String symbol)? onTapStock;

  const WatchlistStockList({
    super.key,
    required this.watchlist,
    this.onTapStock,
  });

  @override
  Widget build(BuildContext context) {
    return ReorderableListView.builder(
      padding: const EdgeInsets.only(bottom: 96),
      buildDefaultDragHandles: false,
      itemCount: watchlist.symbols.length,
      onReorderItem: (oldIndex, newIndex) => unawaited(
        context.read<WatchlistCubit>().reorderStocks(
          watchlist.id,
          oldIndex,
          newIndex,
        ),
      ),
      itemBuilder: (context, index) {
        final symbol = watchlist.symbols[index];
        return Dismissible(
          key: ValueKey('dismiss_$symbol'),
          direction: DismissDirection.endToStart,
          background: const _DismissBackground(),
          onDismissed: (_) => unawaited(_removeWithUndo(context, symbol)),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border)),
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
    );
  }

  /// Removes immediately (the swipe already happened) and offers undo,
  /// which restores the stock at its original position.
  Future<void> _removeWithUndo(BuildContext context, String symbol) async {
    final cubit = context.read<WatchlistCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final token = await cubit.removeWithUndo(watchlist.id, symbol);
    if (token == null) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.stockRemoved(symbol)),
          // With an action, SnackBar persists by default; undo is only
          // offered for a few seconds.
          persist: false,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: l10n.undo,
            onPressed: () => unawaited(cubit.restoreStock(token)),
          ),
        ),
      );
  }
}

class _DismissBackground extends StatelessWidget {
  const _DismissBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: AppSpace.xl),
      color: AppColors.lossSubtle,
      child: Text(
        context.l10n.remove,
        style: AppTypography.bodySmall.copyWith(
          color: AppColors.loss,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
