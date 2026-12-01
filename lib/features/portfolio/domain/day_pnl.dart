import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';

/// Shares of a holding bought today and what they cost, in integer paise.
class TodayBuys {
  final int quantity;
  final int costPaise;
  const TodayBuys(this.quantity, this.costPaise);
  static const none = TodayBuys(0, 0);
}

/// Today's buys per symbol from [orders] (local calendar day of [now]).
Map<String, TodayBuys> todayBuys(Iterable<Order> orders, DateTime now) {
  final out = <String, TodayBuys>{};
  for (final o in orders) {
    if (o.side != OrderSide.buy) continue;
    final t = o.timestamp.toLocal();
    if (t.year != now.year || t.month != now.month || t.day != now.day) {
      continue;
    }
    final b = out[o.symbol] ?? TodayBuys.none;
    out[o.symbol] = TodayBuys(
      b.quantity + o.quantity,
      b.costPaise + o.totalValuePaise,
    );
  }
  return out;
}

/// Realized P&L of sells executed today (local calendar day of [now]).
int todayRealizedPaise(Iterable<Order> orders, DateTime now) {
  var sum = 0;
  for (final o in orders) {
    if (o.side != OrderSide.sell) continue;
    final t = o.timestamp.toLocal();
    if (t.year == now.year && t.month == now.month && t.day == now.day) {
      sum += o.realizedPnlPaise ?? 0;
    }
  }
  return sum;
}

/// Day P&L of [h] (Zerodha style): shares carried from before today move
/// from previous close, shares bought today move from their buy price.
///
/// `carried x (ltp - prevClose) + todayQty x ltp - todayCost`.
/// If today's sells left fewer shares than were bought today, the remaining
/// shares are all treated as today's, at today's average buy price.
int dayPnlPaise(Holding h, TodayBuys today, int ltpPaise, int prevClosePaise) {
  var todayQty = today.quantity;
  var todayCost = today.costPaise;
  if (todayQty > h.quantity) {
    todayCost = h.quantity == 0
        ? 0
        : (BigInt.from(todayCost) *
                  BigInt.from(h.quantity) ~/
                  BigInt.from(todayQty))
              .toInt();
    todayQty = h.quantity;
  }
  final carried = h.quantity - todayQty;
  return carried * (ltpPaise - prevClosePaise) +
      todayQty * ltpPaise -
      todayCost;
}
