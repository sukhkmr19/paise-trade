import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/core/l10n/app_localizations.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/app_empty_state.dart';
import 'package:trading_app/core/widgets/app_text_field.dart';

/// Reusable Modal Bottom Sheet for selecting and adding stocks to a watchlist.
/// Uses common design tokens and reusable widgets ([AppTextField], [AppEmptyState]).
class StockPickerSheet extends StatefulWidget {
  final List<String> currentSymbols;
  final Function(String symbol) onStockToggled;

  const StockPickerSheet({
    super.key,
    required this.currentSymbols,
    required this.onStockToggled,
  });

  static Future<void> show(
    BuildContext context, {
    required List<String> currentSymbols,
    required Function(String symbol) onStockToggled,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StockPickerSheet(
        currentSymbols: currentSymbols,
        onStockToggled: onStockToggled,
      ),
    );
  }

  @override
  State<StockPickerSheet> createState() => _StockPickerSheetState();
}

class _StockPickerSheetState extends State<StockPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final allSymbols = AppConstants.availableSymbols;
    final filteredSymbols = allSymbols.where((symbol) {
      final fullName = AppConstants.stockFullNames[symbol] ?? '';
      final query = _searchQuery.toLowerCase().trim();
      if (query.isEmpty) return true;
      return symbol.toLowerCase().contains(query) ||
          fullName.toLowerCase().contains(query);
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            children: [
              // Drag Handle
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              // Header Title
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    l10n.addStocks,
                    style: AppTypography.h2,
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Reusable Search Input
              AppTextField(
                controller: _searchController,
                labelText: l10n.searchStocks,
                prefixIcon: Icons.search,
                onChanged: (value) {
                  setState(() {
                    _searchQuery = value;
                  });
                },
              ),
              const SizedBox(height: 12),
              // Stock List
              Expanded(
                child: filteredSymbols.isEmpty
                    ? AppEmptyState(
                        icon: Icons.search_off,
                        title: l10n.noStocksFound,
                        description: 'No stocks matching "$_searchQuery"',
                      )
                    : ListView.separated(
                        controller: scrollController,
                        itemCount: filteredSymbols.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: AppColors.border),
                        itemBuilder: (context, index) {
                          final symbol = filteredSymbols[index];
                          final fullName =
                              AppConstants.stockFullNames[symbol] ?? symbol;
                          final isAdded = widget.currentSymbols.contains(symbol);

                          return ListTile(
                            key: ValueKey('picker_$symbol'),
                            title: Text(
                              symbol,
                              style: AppTypography.h3,
                            ),
                            subtitle: Text(
                              fullName,
                              style: AppTypography.bodySmall,
                            ),
                            trailing: isAdded
                                ? Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: AppColors.gain,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.check,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  )
                                : OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                    ),
                                    onPressed: () {
                                      widget.onStockToggled(symbol);
                                      setState(() {});
                                    },
                                    icon: const Icon(Icons.add, size: 16),
                                    label: Text(l10n.add),
                                  ),
                            onTap: () {
                              widget.onStockToggled(symbol);
                              setState(() {});
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}
