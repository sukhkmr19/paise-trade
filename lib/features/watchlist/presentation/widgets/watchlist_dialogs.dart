import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:paise_trade/core/theme/app_colors.dart';
import 'package:paise_trade/features/watchlist/presentation/stock_picker_sheet.dart';
import 'package:paise_trade/features/watchlist/presentation/watchlist_cubit.dart';
import 'package:paise_trade/features/watchlist/presentation/widgets/watchlist_name_dialog.dart';

/// Create / rename share one dialog that owns (and disposes) its
/// controller, awaits the cubit, shows the rejection inline and only
/// closes on success.
void showCreateWatchlistDialog(BuildContext context) {
  final cubit = context.read<WatchlistCubit>();
  unawaited(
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
    ),
  );
}

void showRenameWatchlistDialog(
  BuildContext context,
  String watchlistId,
  String currentName,
) {
  final cubit = context.read<WatchlistCubit>();
  unawaited(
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
    ),
  );
}

void confirmDeleteWatchlist(
  BuildContext context,
  String watchlistId,
  String name,
) {
  final l10n = context.l10n;
  final cubit = context.read<WatchlistCubit>();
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
              unawaited(cubit.deleteWatchlist(watchlistId));
              Navigator.pop(dialogCtx);
            },
            child: Text(l10n.delete),
          ),
        ],
      ),
    ),
  );
}

/// Opens the stock picker for the active watchlist, if any.
void showActiveStockPicker(BuildContext context) {
  final id = context.read<WatchlistCubit>().state.activeWatchlistId;
  if (id == null) return;
  unawaited(StockPickerSheet.show(context, watchlistId: id));
}
