import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:paise_trade/core/theme/app_colors.dart';
import 'package:paise_trade/core/theme/app_spacing.dart';
import 'package:paise_trade/core/theme/app_typography.dart';
import 'package:paise_trade/features/watchlist/domain/watchlist.dart';
import 'package:paise_trade/features/watchlist/presentation/watchlist_cubit.dart';
import 'package:paise_trade/features/watchlist/presentation/watchlist_state.dart';
import 'package:paise_trade/features/watchlist/presentation/widgets/watchlist_dialogs.dart';

/// Horizontal watchlist selector pills plus a "new list" pill.
///
/// The active tab's menu lives beside the selection tap area rather than inside
/// `FilterChip.avatar`, so `_RenderChip.hitTest` never intercepts menu taps.
class WatchlistTabsHeader extends StatelessWidget {
  final WatchlistState state;

  const WatchlistTabsHeader({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    // Height follows the text scale so pills are never clipped.
    return Container(
      height: 16 + MediaQuery.textScalerOf(context).scale(38).clamp(38, 96),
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
              label: Text(context.l10n.newList),
              onPressed: () => showCreateWatchlistDialog(context),
            );
          }
          final watchlist = state.watchlists[index];
          final isSelected = watchlist.id == state.activeWatchlistId;
          return Material(
            key: ValueKey('tab_${watchlist.id}'),
            color: isSelected ? AppColors.surfaceRaised : AppColors.background,
            shape: StadiumBorder(
              side: BorderSide(
                color: isSelected
                    ? AppColors.textPrimary
                    : AppColors.borderStrong,
                width: isSelected ? 1.2 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                InkWell(
                  onTap: () => context.read<WatchlistCubit>().selectWatchlist(
                    watchlist.id,
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      AppSpace.md + 2,
                      AppSpace.xs + 2,
                      isSelected ? AppSpace.xs : AppSpace.md + 2,
                      AppSpace.xs + 2,
                    ),
                    child: Text(
                      watchlist.name,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: isSelected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                if (isSelected)
                  _WatchlistTabMenu(
                    watchlist: watchlist,
                    canDelete: state.watchlists.length > 1,
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Rename / delete menu shown on the selected tab.
class _WatchlistTabMenu extends StatelessWidget {
  final Watchlist watchlist;
  final bool canDelete;

  const _WatchlistTabMenu({required this.watchlist, required this.canDelete});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopupMenuButton<String>(
      tooltip: l10n.watchlistOptions,
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.sm),
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      icon: const Icon(Icons.more_vert, size: 18, color: AppColors.textPrimary),
      onSelected: (action) {
        if (action == 'rename') {
          showRenameWatchlistDialog(context, watchlist.id, watchlist.name);
        } else if (action == 'delete') {
          confirmDeleteWatchlist(context, watchlist.id, watchlist.name);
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
        if (canDelete)
          PopupMenuItem(
            value: 'delete',
            child: Row(
              children: [
                const Icon(Icons.delete, size: 16, color: AppColors.loss),
                const SizedBox(width: 8),
                Text(
                  l10n.deleteWatchlist,
                  style: const TextStyle(color: AppColors.loss),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
