import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/core/l10n/app_localizations.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/app_badge.dart';
import 'package:trading_app/features/market/presentation/debug_sheet.dart';
import 'package:trading_app/features/market/presentation/quote_tile.dart';

/// Market Overview screen displaying live updating quotes for all available symbols in **ApexTrader**.
class MarketPage extends StatelessWidget {
  final bool showPerformanceOverlay;
  final ValueChanged<bool>? onTogglePerformanceOverlay;
  final Locale? currentLocale;
  final ValueChanged<Locale>? onLocaleChanged;
  final ValueChanged<String>? onStockSelected;

  const MarketPage({
    super.key,
    this.showPerformanceOverlay = false,
    this.onTogglePerformanceOverlay,
    this.currentLocale,
    this.onLocaleChanged,
    this.onStockSelected,
  });

  void _openDebugSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) {
        return DebugSheet(
          showPerformanceOverlay: showPerformanceOverlay,
          onTogglePerformanceOverlay: onTogglePerformanceOverlay,
          currentLocale: currentLocale,
          onLocaleChanged: onLocaleChanged,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final symbols = AppConstants.availableSymbols;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(
              l10n.appTitle,
              style: AppTypography.h2,
            ),
            const SizedBox(width: 10),
            // Reusable AppBadge for Live Status
            AppBadge(
              text: l10n.live,
              color: AppColors.gain,
              icon: Icons.circle,
              fontSize: 8,
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: l10n.debugFeedSettings,
            onPressed: () => _openDebugSheet(context),
          ),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.only(top: 8, bottom: 80),
        itemCount: symbols.length,
        itemBuilder: (context, index) {
          final symbol = symbols[index];
          return QuoteTile(
            symbol: symbol,
            onTap: onStockSelected,
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l10n.debugFeedSettings,
        onPressed: () => _openDebugSheet(context),
        child: const Icon(Icons.tune),
      ),
    );
  }
}
