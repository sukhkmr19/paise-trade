import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paise_trade/core/constants.dart';
import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:paise_trade/core/money.dart';
import 'package:paise_trade/core/theme/app_colors.dart';
import 'package:paise_trade/core/theme/app_spacing.dart';
import 'package:paise_trade/core/theme/app_typography.dart';
import 'package:paise_trade/core/widgets/app_empty_state.dart';
import 'package:paise_trade/core/widgets/live_value_builder.dart';
import 'package:paise_trade/core/widgets/market_widgets.dart';
import 'package:paise_trade/features/market/domain/market_feed.dart';
import 'package:paise_trade/features/market/domain/quote.dart';
import 'package:paise_trade/features/watchlist/presentation/watchlist_cubit.dart';
import 'package:paise_trade/features/watchlist/presentation/watchlist_state.dart';

/// Searchable picker that toggles stocks in a watchlist, showing stock
/// emblems, live prices, selected progress, and clear Add/Added pills.
///
/// The check state is read live from [WatchlistCubit] (not a snapshot), and
/// tapping an added stock removes it.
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
      backgroundColor: AppColors.modalSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
    final compact = isCompactMetrics(context);
    final q = _query.toLowerCase().trim();
    final symbols = AppConstants.symbols.where((s) {
      final name = (AppConstants.stockFullNames[s] ?? '').toLowerCase();
      return q.isEmpty || s.toLowerCase().contains(q) || name.contains(q);
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      minChildSize: 0.45,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) =>
          BlocBuilder<WatchlistCubit, WatchlistState>(
            builder: (context, state) {
              final active = state.watchlists
                  .where((w) => w.id == widget.watchlistId)
                  .firstOrNull;
              final current = active?.symbols ?? const <String>[];

              return Column(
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
                      AppSpace.xs,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(l10n.addStocks, style: AppTypography.h2),
                              const SizedBox(height: 2),
                              Text(
                                '${active?.name ?? l10n.watchlist} · '
                                '${l10n.selectedOfTotal(current.length, AppConstants.symbols.length)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodySmall,
                              ),
                            ],
                          ),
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
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.gutter,
                      AppSpace.sm,
                      AppSpace.gutter,
                      AppSpace.sm,
                    ),
                    child: TextField(
                      controller: _search,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: l10n.searchStocks,
                        prefixIcon: const Icon(Icons.search, size: 20),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                key: const ValueKey('clear_picker_search'),
                                tooltip: l10n.clearSearch,
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: () {
                                  _search.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                        isDense: true,
                      ),
                      onChanged: (v) => setState(() => _query = v),
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(
                    child: symbols.isEmpty
                        ? AppEmptyState(
                            icon: Icons.search_off,
                            title: l10n.noStocksFound,
                            description: l10n.noStocksMatching(_query),
                          )
                        : ListView.separated(
                            controller: scrollController,
                            padding: const EdgeInsets.only(bottom: AppSpace.sm),
                            itemCount: symbols.length,
                            separatorBuilder: (_, _) => const Divider(
                              indent: AppSpace.gutter,
                              endIndent: AppSpace.gutter,
                            ),
                            itemBuilder: (context, i) {
                              final s = symbols[i];
                              final added = current.contains(s);
                              return _PickerStockRow(
                                key: ValueKey('picker_$s'),
                                symbol: s,
                                added: added,
                                compact: compact,
                                onTap: () => context
                                    .read<WatchlistCubit>()
                                    .toggleStock(widget.watchlistId, s),
                              );
                            },
                          ),
                  ),
                  Container(
                    padding: EdgeInsets.fromLTRB(
                      AppSpace.gutter,
                      AppSpace.sm + 2,
                      AppSpace.gutter,
                      AppSpace.sm +
                          2 +
                          MediaQuery.viewInsetsOf(context).bottom +
                          MediaQuery.viewPaddingOf(context).bottom,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.modalSurface,
                      border: Border(top: BorderSide(color: AppColors.border)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.selectedOfTotal(
                              current.length,
                              AppConstants.symbols.length,
                            ),
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpace.md),
                        FilledButton(
                          key: const ValueKey('picker_done_btn'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.onPrimary,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.xl,
                              vertical: AppSpace.sm + 2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                          ),
                          onPressed: () => Navigator.pop(context),
                          child: Text(l10n.done),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
    );
  }
}

class _PickerStockRow extends StatelessWidget {
  final String symbol;
  final bool added;
  final bool compact;
  final VoidCallback onTap;

  const _PickerStockRow({
    super.key,
    required this.symbol,
    required this.added,
    required this.compact,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final name = AppConstants.stockFullNames[symbol] ?? symbol;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.gutter,
          vertical: AppSpace.sm + 4,
        ),
        child: Row(
          children: [
            if (!compact) ...[
              StockEmblem(symbol: symbol, size: 36),
              const SizedBox(width: AppSpace.md),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(symbol, style: AppTypography.h3),
                  const SizedBox(height: 2),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            RepaintBoundary(
              child: LiveValueBuilder<Quote>(
                valueListenable: context.read<MarketFeed>().watch(symbol),
                builder: (context, quote) {
                  if (!quote.isAvailable) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(right: AppSpace.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          PaiseMoney.fromPaise(quote.ltpPaise).format(),
                          style: AppTypography.numSmall.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        ChangeText(
                          changePaise: quote.changePaise,
                          changePercent: quote.changePercent,
                          showAmount: false,
                          style: AppTypography.caption,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: added ? AppColors.gainSubtle : AppColors.surfaceRaised,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(
                  color: added
                      ? AppColors.gain.withValues(alpha: 0.4)
                      : AppColors.borderStrong,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    added ? Icons.check_circle : Icons.add_circle_outline,
                    size: 16,
                    color: added ? AppColors.gain : AppColors.textPrimary,
                    semanticLabel: added
                        ? l10n.pickerAdded(symbol)
                        : l10n.pickerAdd(symbol),
                  ),
                  if (!compact) ...[
                    const SizedBox(width: 5),
                    Text(
                      added ? l10n.addedLabel : l10n.add,
                      style: AppTypography.caption.copyWith(
                        color: added ? AppColors.gain : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
