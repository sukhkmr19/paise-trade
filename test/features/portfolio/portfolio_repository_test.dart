import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paise_trade/core/storage/local_store.dart';
import 'package:paise_trade/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:paise_trade/features/portfolio/domain/order_rejection.dart';
import 'package:paise_trade/features/portfolio/domain/order.dart';

void main() {
  late LocalStore localStore;
  late PortfolioRepositoryImpl repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    localStore = LocalStore(prefs: prefs);
    repository = PortfolioRepositoryImpl(localStore: localStore);
  });

  test('wallet, holdings and order history survive a restart', () async {
    await repository.placeBuyOrder(
      symbol: 'TCS',
      quantity: 3,
      pricePaise: 412050,
    );
    await repository.placeSellOrder(
      symbol: 'TCS',
      quantity: 1,
      pricePaise: 413000,
    );

    // A new repository over the same storage = the app after a restart.
    final restarted = PortfolioRepositoryImpl(localStore: localStore);
    final snap = await restarted.getSnapshot();

    expect(snap.wallet.balancePaise, 100000000 - 3 * 412050 + 413000);
    expect(snap.holdings.single.quantity, 2);
    expect(snap.orders.map((o) => o.side), [OrderSide.sell, OrderSide.buy]);
  });

  test(
    'Initial state: wallet balance is ₹10,00,000 (100,000,000 paise)',
    () async {
      final wallet = (await repository.getSnapshot()).wallet;
      final holdings = (await repository.getSnapshot()).holdings;
      final orders = (await repository.getSnapshot()).orders;

      expect(wallet.balancePaise, equals(100000000));
      expect(holdings, isEmpty);
      expect(orders, isEmpty);
    },
  );

  test(
    'placeBuyOrder deducts wallet balance, adds holding, and appends order',
    () async {
      // Buy 10 shares of RELIANCE @ ₹2,900.00 (290,000 paise) = 2,900,000 paise total order value
      final order = await repository.placeBuyOrder(
        symbol: 'RELIANCE',
        quantity: 10,
        pricePaise: 290000,
      );

      expect(order.symbol, equals('RELIANCE'));
      expect(order.side, equals(OrderSide.buy));
      expect(order.quantity, equals(10));

      final wallet = (await repository.getSnapshot()).wallet;
      final holdings = (await repository.getSnapshot()).holdings;
      final orders = (await repository.getSnapshot()).orders;

      expect(
        wallet.balancePaise,
        equals(100000000 - 2900000),
      ); // 97,100,000 paise
      expect(holdings.length, equals(1));
      expect(holdings.first.symbol, equals('RELIANCE'));
      expect(holdings.first.quantity, equals(10));
      expect(holdings.first.totalCostPaise, equals(2900000));

      expect(orders.length, equals(1));
      expect(orders.first.symbol, equals('RELIANCE'));
    },
  );

  test('placeBuyOrder rejects with InsufficientBalance when funds are insufficient', () async {
    expect(
      () => repository.placeBuyOrder(
        symbol: 'TCS',
        quantity: 1000,
        pricePaise: 400000, // ₹4,00,00,000 > ₹10,00,000
      ),
      throwsA(
        isA<OrderRejectedException>().having(
          (e) => e.rejection,
          'rejection',
          isA<InsufficientBalance>(),
        ),
      ),
    );
  });

  test('placeSellOrder credits wallet, reduces holding proportionally, and removes when 0', () async {
    // 1. First Buy 10 RELIANCE @ 200,000 paise = 2,000,000 total cost
    await repository.placeBuyOrder(
      symbol: 'RELIANCE',
      quantity: 10,
      pricePaise: 200000,
    );

    // 2. Sell 4 RELIANCE @ 250,000 paise = 1,000,000 order value
    // Removed cost = (2,000,000 * 4) ~/ 10 = 800,000 paise
    final sellOrder = await repository.placeSellOrder(
      symbol: 'RELIANCE',
      quantity: 4,
      pricePaise: 250000,
    );

    expect(sellOrder.side, equals(OrderSide.sell));

    final wallet = (await repository.getSnapshot()).wallet;
    var holdings = (await repository.getSnapshot()).holdings;

    // Balance = (100,000,000 - 2,000,000) + 1,000,000 = 99,000,000 paise
    expect(wallet.balancePaise, equals(99000000));
    expect(holdings.first.quantity, equals(6));
    expect(
      holdings.first.totalCostPaise,
      equals(1200000),
    ); // 2,000,000 - 800,000

    // 3. Sell remaining 6 shares
    await repository.placeSellOrder(
      symbol: 'RELIANCE',
      quantity: 6,
      pricePaise: 300000,
    );

    holdings = (await repository.getSnapshot()).holdings;
    expect(holdings, isEmpty); // Removed when 0
  });

  test('placeSellOrder rejects with InsufficientHolding when selling unheld or excessive shares', () async {
    expect(
      () => repository.placeSellOrder(
        symbol: 'INFY',
        quantity: 5,
        pricePaise: 180000,
      ),
      throwsA(
        isA<OrderRejectedException>().having(
          (e) => e.rejection,
          'rejection',
          isA<InsufficientHolding>(),
        ),
      ),
    );
  });
}
