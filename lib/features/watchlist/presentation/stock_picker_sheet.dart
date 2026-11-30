import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/app_empty_state.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_cubit.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_state.dart';

/// Searchable picker that toggles stocks in a watchlist.
///
/// The check state is read live from [WatchlistCubit] (not a snapshot), and
/// tapping an added stock removes it (review #37).
class StockPickerSheet extends StatefulWidget {
  final String watchlistId;
  const StockPickerSheet({super.key, required this.watchlistId});

  static Future<void> show(
    BuildContext context, {
    required String watchlistId,
  }) {
    final cubit = context.read<WatchlistCubit>();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      // Re-provide the cubit: the sheet is a separate route.
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: StockPickerSheet(watchlistId: watchlistId),
      ),
    );
  }

  @override
  State<StockPickerSheet> createState() => _StockPickerSheetState();
}

class _StockPickerSheetState extends State<StockPickerSheet> {
  final _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final q = _query.toLowerCase().trim();
    final symbols = AppConstants.availableSymbols.where((s) {
      final name = (AppConstants.stockFullNames[s] ?? '').toLowerCase();
      return q.isEmpty || s.toLowerCase().contains(q) || name.contains(q);
    }).toList();

    return Padding(
      // Keep the list above the keyboard (review #83).
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: DraggableScrollableSheet(
        initialChildSize: 0.75,
        minChildSize: 0.4,
        maxChildSize: 0.95,
        expand: false,
        builder: (context, scrollController) => Column(
          children: [
            const SizedBox(height: AppSpace.md),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.borderStrong,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.gutter,
                AppSpace.sm,
                AppSpace.xs,
                AppSpace.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(l10n.addStocks, style: AppTypography.h2),
                  ),
                  IconButton(
                    tooltip: l10n.done,
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.gutter),
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: l10n.searchStocks,
                  prefixIcon: const Icon(Icons.search),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            Expanded(
              child: symbols.isEmpty
                  ? AppEmptyState(
                      icon: Icons.search_off,
                      title: l10n.noStocksFound,
                      description: l10n.noStocksMatching(_query),
                    )
                  : BlocBuilder<WatchlistCubit, WatchlistState>(
                      builder: (context, state) {
                        final current =
                            state.watchlists
                                .where((w) => w.id == widget.watchlistId)
                                .firstOrNull
                                ?.symbols ??
                            const <String>[];
                        return ListView.separated(
                          controller: scrollController,
                          itemCount: symbols.length,
                          separatorBuilder: (_, _) => const Divider(
                            indent: AppSpace.gutter,
                            endIndent: AppSpace.gutter,
                          ),
                          itemBuilder: (context, i) {
                            final s = symbols[i];
                            final added = current.contains(s);
                            final cubit = context.read<WatchlistCubit>();
                            void toggle() => added
                                ? cubit.removeStockFromWatchlist(
                                    widget.watchlistId,
                                    s,
                                  )
                                : cubit.addStockToWatchlist(
                                    widget.watchlistId,
                                    s,
                                  );
                            return ListTile(
                              key: ValueKey('picker_$s'),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: AppSpace.gutter,
                              ),
                              title: Text(s, style: AppTypography.h3),
                              subtitle: Text(
                                AppConstants.stockFullNames[s] ?? s,
                                style: AppTypography.caption,
                              ),
                              trailing: Icon(
                                added
                                    ? Icons.check_circle
                                    : Icons.add_circle_outline,
                                color: added
                                    ? AppColors.gain
                                    : AppColors.textSecondary,
                                semanticLabel: added
                                    ? l10n.pickerAdded(s)
                                    : l10n.pickerAdd(s),
                              ),
                              onTap: toggle,
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
