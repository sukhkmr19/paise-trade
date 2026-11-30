import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';

/// Price used to value a holding. Rows, the summary and sorting all use this
/// one rule, so the summary always equals the sum of the rows. A symbol with
/// no live price is valued at cost (P&L 0) instead of at zero.
int markPaise(Holding h, Quote q) =>
    q.isAvailable ? q.ltpPaise : h.avgCostPaise;
