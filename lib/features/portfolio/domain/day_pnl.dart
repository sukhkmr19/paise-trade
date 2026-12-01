import 'package:trading_app/features/portfolio/domain/order.dart';

/// What happened in one symbol today, in integer paise.
class TodayFlow {
  final int boughtQty;
  final int buyCostPaise;
  final int soldQty;
  final int sellProceedsPaise;

  const TodayFlow({
    this.boughtQty = 0,
    this.buyCostPaise = 0,
    this.soldQty = 0,
    this.sellProceedsPaise = 0,
  });

  static const none = TodayFlow();

  TodayFlow add(Order o) => o.side == OrderSide.buy
      ? TodayFlow(
          boughtQty: boughtQty + o.quantity,
          buyCostPaise: buyCostPaise + o.totalValuePaise,
          soldQty: soldQty,
          sellProceedsPaise: sellProceedsPaise,
        )
      : TodayFlow(
          boughtQty: boughtQty,
          buyCostPaise: buyCostPaise,
          soldQty: soldQty + o.quantity,
          sellProceedsPaise: sellProceedsPaise + o.totalValuePaise,
        );
}

bool _isSameDay(DateTime t, DateTime now) {
  final l = t.toLocal();
  return l.year == now.year && l.month == now.month && l.day == now.day;
}

/// Today's buys and sells per symbol (local calendar day of [now]).
Map<String, TodayFlow> todayFlows(Iterable<Order> orders, DateTime now) {
  final out = <String, TodayFlow>{};
  for (final o in orders) {
    if (!_isSameDay(o.timestamp, now)) continue;
    out[o.symbol] = (out[o.symbol] ?? TodayFlow.none).add(o);
  }
  return out;
}

/// Day P&L of one symbol, from cash flows:
///
/// `value now - value at previous close of the shares held at day start
///  - cash paid today + cash received today`.
///
/// Shares held at day start = held now + sold today - bought today. Carried
/// shares are measured from previous close (also when they are sold today),
/// and shares bought today from their buy price. This matches how Indian
/// brokers report day P&L, for any mix of buys and sells.
int dayPnlPaise({
  required int heldQty,
  required TodayFlow flow,
  required int ltpPaise,
  required int prevClosePaise,
}) {
  var startQty = heldQty + flow.soldQty - flow.boughtQty;
  if (startQty < 0) startQty = 0;
  return heldQty * ltpPaise -
      startQty * prevClosePaise -
      flow.buyCostPaise +
      flow.sellProceedsPaise;
}
