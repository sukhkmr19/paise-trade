import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository_impl.dart';

void main() {
  Future<PortfolioRepositoryImpl> repo([Map<String, Object>? prefs]) async {
    SharedPreferences.setMockInitialValues(prefs ?? {});
    return PortfolioRepositoryImpl(
      localStore: LocalStore(prefs: await SharedPreferences.getInstance()),
    );
  }

  test('concurrent orders do not lose updates', () async {
    final r = await repo();
    await Future.wait([
      for (var i = 0; i < 20; i++)
        r.placeBuyOrder(symbol: 'TCS', quantity: 1, pricePaise: 10000),
    ]);
    final h = ((await r.getSnapshot()).holdings).single;
    expect(h.quantity, 20);
    expect(
      ((await r.getSnapshot()).wallet).balancePaise,
      100000000 - 20 * 10000,
    );
    final ids = ((await r.getSnapshot()).orders).map((o) => o.id).toSet();
    expect(ids.length, 20, reason: 'order ids must be unique');
  });

  test('a corrupt stored item is skipped, the rest still loads', () async {
    final r = await repo({
      LocalStore.portfolioKey: jsonEncode({
        'balancePaise': 5000,
        'holdings': [
          {'symbol': 'TCS', 'quantity': 2, 'totalCostPaise': 800000},
          {'symbol': 'BAD', 'quantity': 'x'},
          42,
        ],
        'orders': [
          {
            'id': '1',
            'symbol': 'TCS',
            'side': 'weird',
            'quantity': 1,
            'pricePaise': 1,
            'timestamp': '2026-11-30T10:00:00.000',
          },
        ],
      }),
    });
    expect(((await r.getSnapshot()).holdings).map((h) => h.symbol), ['TCS']);
    expect(
      (await r.getSnapshot()).orders,
      isEmpty,
      reason: 'unknown side is not a buy',
    );
    expect(((await r.getSnapshot()).wallet).balancePaise, 5000);
  });

  test('repository rejects out-of-range quantity/price itself', () async {
    final r = await repo();
    expect(
      () => r.placeBuyOrder(symbol: 'TCS', quantity: 1 << 62, pricePaise: 4),
      throwsArgumentError,
    );
    expect(
      () => r.placeBuyOrder(symbol: 'TCS', quantity: 1, pricePaise: 1 << 40),
      throwsArgumentError,
    );
    expect(((await r.getSnapshot()).wallet).balancePaise, 100000000);
  });

  test(
    'partial sell of a huge position keeps exact cost (no int overflow)',
    () async {
      final r = await repo();
      // Seed a position whose totalCost x qty exceeds 2^63.
      await r.localStore.savePortfolio({
        'balancePaise': 0,
        'holdings': [
          {
            'symbol': 'LT',
            'quantity': 1000000,
            'totalCostPaise': 999999999000000,
          },
        ],
        'orders': <Object>[],
      });
      await r.placeSellOrder(symbol: 'LT', quantity: 999999, pricePaise: 100);
      final h = ((await r.getSnapshot()).holdings).single;
      expect(h.quantity, 1);
      // 999999999000000 * 999999 / 1000000 = 999998999000001 (floor) removed
      expect(h.totalCostPaise, 999999999000000 - 999998999000001);
    },
  );
}
