import 'package:material_ui/material_ui.dart';
import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:paise_trade/core/theme/app_colors.dart';
import 'package:paise_trade/core/theme/app_spacing.dart';
import 'package:paise_trade/features/market/presentation/quote_tile.dart';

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
      flash: true,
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
