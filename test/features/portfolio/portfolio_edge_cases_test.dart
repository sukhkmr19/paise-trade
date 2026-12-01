import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/features/portfolio/data/portfolio_json.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:trading_app/features/portfolio/domain/day_pnl.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/presentation/portfolio_cubit.dart';
import 'package:trading_app/features/trading/presentation/ticket_cubit.dart';

void main() {
  test("a same-day round trip counts in today's P&L", () async {
    SharedPreferences.setMockInitialValues({});
    final repo = PortfolioRepositoryImpl(
      localStore: LocalStore(prefs: await SharedPreferences.getInstance()),
    );
    await repo.placeBuyOrder(symbol: 'TCS', quantity: 10, pricePaise: 10000);
    await repo.placeSellOrder(symbol: 'TCS', quantity: 10, pricePaise: 12000);
    final orders = (await repo.getSnapshot()).orders;
    expect(todayRealizedPaise(orders, DateTime.now()), 10 * 2000);
    // A sell from another day does not count.
    expect(todayRealizedPaise(orders, DateTime(2000)), 0);
  });

  test(
    'order timestamps are stored in UTC and read back as the same instant',
    () {
      final local = DateTime(2026, 12, 1, 15, 30);
      final o = Order(
        id: '1',
        symbol: 'TCS',
        side: OrderSide.buy,
        quantity: 1,
        pricePaise: 100,
        timestamp: local,
      );
      final json = o.toJson();
      expect(json['timestamp'] as String, endsWith('Z'));
      expect(
        OrderJson.fromJson(json).timestamp.isAtSameMomentAs(local),
        isTrue,
      );
    },
  );

  test('submit is blocked when the symbol has no live price', () async {
    SharedPreferences.setMockInitialValues({});
    final feed = MockPriceFeed();
    addTearDown(feed.dispose);
    final portfolio = PortfolioCubit(
      repository: PortfolioRepositoryImpl(
        localStore: LocalStore(prefs: await SharedPreferences.getInstance()),
      ),
    );
    await portfolio.loadPortfolio();
    final ticket = TicketCubit(
      symbol: 'DELISTED',
      feed: feed,
      portfolio: portfolio,
    );
    final outcome = await ticket.submit();
    expect((outcome! as SubmitBlocked).issue, isA<PriceUnavailable>());
    expect(portfolio.state.orders, isEmpty);
    await ticket.close();
  });
}
