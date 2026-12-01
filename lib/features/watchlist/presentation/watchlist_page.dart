import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/features/profile/presentation/profile_page.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_cubit.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_state.dart';
import 'package:trading_app/features/watchlist/presentation/widgets/watchlist_body.dart';
import 'package:trading_app/features/watchlist/presentation/widgets/watchlist_dialogs.dart';

/// Screen for managing multiple watchlists, reordering stocks via drag-and-drop,
/// adding stocks via modal picker, and launching order tickets.
/// Built from design tokens and shared widgets.
class WatchlistPage extends StatelessWidget {
  final void Function(String symbol)? onTapStock;
  final VoidCallback? onOpenProfile;

  const WatchlistPage({super.key, this.onTapStock, this.onOpenProfile});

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
              onPressed: () => showCreateWatchlistDialog(context),
            ),
            if (onOpenProfile != null)
              ProfileAvatarButton(onPressed: onOpenProfile!),
          ],
        ),
        body: WatchlistBody(onTapStock: onTapStock),
        floatingActionButton: const _AddStocksFab(),
      ),
    );
  }
}

/// Shown only when the active watchlist already has stocks; the empty
/// state carries its own "Add stocks" action.
class _AddStocksFab extends StatelessWidget {
  const _AddStocksFab();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WatchlistCubit, WatchlistState>(
      builder: (context, state) {
        final hasStocks = state.activeWatchlist?.symbols.isNotEmpty ?? false;
        if (state.activeWatchlistId == null || !hasStocks) {
          return const SizedBox.shrink();
        }
        return FloatingActionButton.extended(
          key: const ValueKey('add_stocks_fab'),
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          elevation: 0,
          onPressed: () => showActiveStockPicker(context),
          icon: const Icon(Icons.add),
          label: Text(context.l10n.addStocks),
        );
      },
    );
  }
}
