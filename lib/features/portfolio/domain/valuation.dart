import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';

/// Price used to value a holding. Rows, the summary and sorting all use this
/// rule. A symbol with no live price is valued at cost (P&L 0), not at zero.
int markPaise(Holding h, Quote q) =>
    q.isAvailable ? q.ltpPaise : h.avgCostPaise;

enum SortOption { pnlDesc, pnlAsc, symbolAsc, valueDesc }

/// Holdings sorted by [option] using [marks] (symbol -> mark price).
/// Keys are computed once per holding; ties break on symbol so the order is
/// stable between re-sorts.
List<Holding> sortHoldings(
  List<Holding> holdings,
  SortOption option,
  Map<String, int> marks,
) {
  if (option == SortOption.symbolAsc) {
    return [...holdings]..sort((a, b) => a.symbol.compareTo(b.symbol));
  }
  int mark(Holding h) => marks[h.symbol] ?? h.avgCostPaise;
  final keyed = [
    for (final h in holdings)
      (
        h,
        option == SortOption.valueDesc
            ? h.currentValuePaise(mark(h))
            : h.unrealizedPnLPaise(mark(h)),
      ),
  ];
  final asc = option == SortOption.pnlAsc;
  keyed.sort((a, b) {
    final c = asc ? a.$2.compareTo(b.$2) : b.$2.compareTo(a.$2);
    return c != 0 ? c : a.$1.symbol.compareTo(b.$1.symbol);
  });
  return [for (final k in keyed) k.$1];
}
