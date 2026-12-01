import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/l10n/user_message.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/widgets/app_empty_state.dart';
import 'package:trading_app/core/widgets/error_banner.dart';
import 'package:trading_app/core/widgets/market_widgets.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_cubit.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_state.dart';
import 'package:trading_app/features/watchlist/presentation/widgets/watchlist_dialogs.dart';
import 'package:trading_app/features/watchlist/presentation/widgets/watchlist_stock_list.dart';
import 'package:trading_app/features/watchlist/presentation/widgets/watchlist_tabs_header.dart';

/// Loading / error / empty states, or the tabs header with the stock list.
class WatchlistBody extends StatelessWidget {
  final void Function(String symbol)? onTapStock;

  const WatchlistBody({super.key, this.onTapStock});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocBuilder<WatchlistCubit, WatchlistState>(
      builder: (context, state) {
        if (state.status == WatchlistStatus.loading &&
            state.watchlists.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        final cubit = context.read<WatchlistCubit>();
        if (state.watchlists.isEmpty && state.status == WatchlistStatus.error) {
          return AppEmptyState.error(
            title: l10n.loadFailedTitle,
            description: userMessage(l10n, state.error),
            retryLabel: l10n.retry,
            onRetry: cubit.loadWatchlists,
          );
        }
        final active = state.activeWatchlist;
        if (active == null) {
          return AppEmptyState(
            icon: Icons.star_outline,
            title: l10n.noActiveWatchlist,
            description: l10n.createFirstWatchlist,
            actionLabel: l10n.createWatchlist,
            onActionPressed: () => showCreateWatchlistDialog(context),
          );
        }
        return Column(
          children: [
            if (state.error != null)
              ErrorBanner(
                message: userMessage(l10n, state.error),
                actionLabel: l10n.retry,
                onAction: cubit.loadWatchlists,
              ),
            WatchlistTabsHeader(state: state),
            const Divider(height: 1, color: AppColors.border),
            if (active.symbols.isNotEmpty)
              ListHeader(
                left: l10n.stocksCount(active.symbols.length),
                right: l10n.marketPrice,
              ),
            Expanded(
              child: active.symbols.isEmpty
                  ? AppEmptyState(
                      icon: Icons.star_outline,
                      title: l10n.emptyWatchlist,
                      description: l10n.emptyWatchlistDescription,
                      actionLabel: l10n.addStocks,
                      onActionPressed: () => showActiveStockPicker(context),
                    )
                  : WatchlistStockList(
                      watchlist: active,
                      onTapStock: onTapStock,
                    ),
            ),
          ],
        );
      },
    );
  }
}
