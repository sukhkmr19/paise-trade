import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:paise_trade/core/storage/local_store.dart';
import 'package:paise_trade/features/market/data/mock_price_feed.dart';
import 'package:paise_trade/features/market/domain/market_feed.dart';
import 'package:paise_trade/features/market/domain/quote.dart';
import 'package:paise_trade/features/portfolio/data/portfolio_json.dart';
import 'package:paise_trade/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:paise_trade/features/portfolio/domain/day_pnl.dart';
import 'package:paise_trade/features/portfolio/domain/holding.dart';
import 'package:paise_trade/features/portfolio/domain/order.dart';
import 'package:paise_trade/features/portfolio/presentation/aggregate_summary_card.dart';
import 'package:paise_trade/features/portfolio/presentation/orders_page.dart';

Order _o(
  String id,
  OrderSide side,
  int qty,
  int price,
  DateTime t, {
  int? realized,
}) => Order(
  id: id,
  symbol: 'TCS',
  side: side,
  quantity: qty,
  pricePaise: price,
  timestamp: t,
  realizedPnlPaise: realized,
);

void main() {
  final now = DateTime(2026, 12, 1, 14);
  final yesterday = DateTime(2026, 11, 30, 10);

  group('day P&L', () {
    int dayOf(List<Order> orders, int held, int ltp, int prev) => dayPnlPaise(
      heldQty: held,
      flow: todayFlows(orders, now)['TCS'] ?? TodayFlow.none,
      ltpPaise: ltp,
      prevClosePaise: prev,
    );

    test('carried shares use previous close, today\'s buys use buy price', () {
      // 10 carried (prev close 100.00) + 5 bought today @ 105.00; ltp 110.00.
      final orders = [
        _o('1', OrderSide.buy, 10, 10000, yesterday),
        _o('2', OrderSide.buy, 5, 10500, now),
      ];
      final today = todayFlows(orders, now)['TCS']!;
      expect(today.boughtQty, 5);
      expect(today.buyCostPaise, 52500);
      // 10 x (11000-10000) + 5 x 11000 - 52500 = 10000 + 2500
      expect(dayOf(orders, 15, 11000, 10000), 12500);
    });

    test('position opened today ignores previous close', () {
      final orders = [_o('1', OrderSide.buy, 4, 10000, now)];
      // Bought @100, ltp 101, prev close 90: day P&L = 4 x 1.00, not 4 x 11.
      expect(dayOf(orders, 4, 10100, 9000), 400);
    });

    test('no orders today matches qty x (ltp - prevClose)', () {
      final orders = [_o('1', OrderSide.buy, 3, 10000, yesterday)];
      expect(todayFlows(orders, now), isEmpty);
      expect(dayOf(orders, 3, 10500, 10200), 900);
    });

    test('bought and partly sold today: only today\'s prices count', () {
      // Bought 10 today @ 100, sold 6 @ 100: 4 remain; ltp 102, prev 90.
      final orders = [
        _o('1', OrderSide.buy, 10, 10000, now),
        _o('2', OrderSide.sell, 6, 10000, now),
      ];
      expect(dayOf(orders, 4, 10200, 9000), 800);
    });

    test('selling carried shares today is measured from previous close', () {
      // 10 carried @ cost 100 (prev close 110), buy 5 today @ 120, sell 8
      // today @ 125, 7 left, ltp 130.
      // Value now 910 + sold 1000 - bought 600 - value at prev close 1100.
      final orders = [
        _o('1', OrderSide.buy, 10, 10000, yesterday),
        _o('2', OrderSide.buy, 5, 12000, now),
        _o('3', OrderSide.sell, 8, 12500, now),
      ];
      expect(dayOf(orders, 7, 13000, 11000), 21000);
    });

    test('carried shares sold out today still count in day P&L', () {
      // 10 carried, prev close 100, all sold today @ 104: day P&L = 40.
      final orders = [
        _o('1', OrderSide.buy, 10, 9000, yesterday),
        _o('2', OrderSide.sell, 10, 10400, now),
      ];
      expect(dayOf(orders, 0, 10600, 10000), 4000);
    });

    testWidgets('summary card uses today\'s buy price', (tester) async {
      final feed = MockPriceFeed();
      feed.updateQuote(
        const Quote(
          symbol: 'TCS',
          ltpPaise: 11000,
          prevClosePaise: 10000,
          seq: 1 << 20,
          dir: 1,
        ),
      );
      const holdings = [
        Holding(symbol: 'TCS', quantity: 15, totalCostPaise: 152500),
      ];
      final orders = [
        _o('2', OrderSide.buy, 5, 10500, now),
        _o('1', OrderSide.buy, 10, 10000, yesterday),
        _o('0', OrderSide.sell, 2, 12000, yesterday, realized: 4000),
      ];
      await tester.pumpWidget(
        RepositoryProvider<MarketFeed>.value(
          value: feed,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: AggregateSummaryCard(
                holdings: holdings,
                cashPaise: 0,
                orders: orders,
                now: () => now,
              ),
            ),
          ),
        ),
      );
      final s = tester.state<AggregateSummaryCardState>(
        find.byType(AggregateSummaryCard),
      );
      expect(s.dayPnlPaise, 12500);
      expect(s.realizedPnlPaise, 4000);
      expect(find.text('Realized P&L'), findsOneWidget);
      feed.updateQuote(
        const Quote(
          symbol: 'TCS',
          ltpPaise: 11100,
          prevClosePaise: 10000,
          seq: (1 << 20) + 1,
          dir: 1,
        ),
      );
      await tester.pump();
      expect(s.dayPnlPaise, 12500 + 15 * 100);
      feed.dispose();
    });

    testWidgets('summary counts a position sold out today', (tester) async {
      final feed = MockPriceFeed();
      feed.updateQuote(
        const Quote(
          symbol: 'TCS',
          ltpPaise: 10600,
          prevClosePaise: 10000,
          seq: 1 << 20,
        ),
      );
      final orders = [
        _o('2', OrderSide.sell, 10, 10400, now, realized: 14000),
        _o('1', OrderSide.buy, 10, 9000, yesterday),
      ];
      await tester.pumpWidget(
        RepositoryProvider<MarketFeed>.value(
          value: feed,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: AggregateSummaryCard(
                holdings: const [],
                cashPaise: 0,
                orders: orders,
                now: () => now,
              ),
            ),
          ),
        ),
      );
      final s = tester.state<AggregateSummaryCardState>(
        find.byType(AggregateSummaryCard),
      );
      // Sold 10 @ 104 against prev close 100: today 40.00, not the 140.00
      // realized against the cost of 90.
      expect(s.dayPnlPaise, 4000);
      expect(s.realizedPnlPaise, 14000);
      feed.dispose();
    });
  });

  group('realized P&L', () {
    late PortfolioRepositoryImpl repo;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      repo = PortfolioRepositoryImpl(
        localStore: LocalStore(prefs: await SharedPreferences.getInstance()),
      );
    });

    test('partial sell records sell value minus removed avg cost', () async {
      final buy = await repo.placeBuyOrder(
        symbol: 'TCS',
        quantity: 3,
        pricePaise: 10001,
      );
      expect(buy.realizedPnlPaise, isNull);
      // cost 30003; removed for 2 = 30003*2~/3 = 20002; sell 2 @ 120.00.
      final sell = await repo.placeSellOrder(
        symbol: 'TCS',
        quantity: 2,
        pricePaise: 12000,
      );
      expect(sell.realizedPnlPaise, 24000 - 20002);
      final h = ((await repo.getSnapshot()).holdings).single;
      expect(h.totalCostPaise, 10001);
      final stored = (await repo.getSnapshot()).orders;
      expect(stored.first.realizedPnlPaise, 3998);
      expect(stored.last.realizedPnlPaise, isNull);
    });

    test('sell to zero removes full cost (loss)', () async {
      await repo.placeBuyOrder(symbol: 'TCS', quantity: 3, pricePaise: 10001);
      await repo.placeSellOrder(symbol: 'TCS', quantity: 2, pricePaise: 12000);
      final last = await repo.placeSellOrder(
        symbol: 'TCS',
        quantity: 1,
        pricePaise: 9000,
      );
      expect(last.realizedPnlPaise, 9000 - 10001);
      expect((await repo.getSnapshot()).holdings, isEmpty);
      // Total realized equals total sell value minus total buy cost.
      expect(
        Order.totalRealizedPaise((await repo.getSnapshot()).orders),
        24000 + 9000 - 30003,
      );
    });

    test('JSON round-trip keeps realized P&L, omits it for buys', () {
      final sell = _o('s', OrderSide.sell, 1, 100, now, realized: -7);
      expect(OrderJson.fromJson(sell.toJson()), sell);
      final buy = _o('b', OrderSide.buy, 1, 100, now);
      expect(buy.toJson().containsKey('realizedPnlPaise'), isFalse);
      expect(OrderJson.fromJson(buy.toJson()).realizedPnlPaise, isNull);
    });

    testWidgets('order row shows realized P&L for sells only', (tester) async {
      Future<void> pump(Order o) => tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: OrderRow(order: o)),
        ),
      );
      await pump(_o('s', OrderSide.sell, 2, 12000, now, realized: 3998));
      expect(find.textContaining('Realized P&L'), findsOneWidget);
      await pump(_o('b', OrderSide.buy, 2, 12000, now));
      expect(find.textContaining('Realized P&L'), findsNothing);
    });
  });
}
