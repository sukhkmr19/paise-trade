import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/core/storage/persistence_exception.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository_impl.dart';

/// A platform store whose disk writes always fail (e.g. disk full).
class FailingStore extends SharedPreferencesStorePlatform {
  final Map<String, Object> values;
  FailingStore([Map<String, Object>? v]) : values = v ?? {};
  @override
  Future<bool> clear() async => false;
  @override
  Future<Map<String, Object>> getAll() async => values;
  @override
  Future<bool> remove(String key) async => false;
  @override
  Future<bool> setValue(String valueType, String key, Object value) async =>
      false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a failed save throws and leaves the portfolio unchanged', () async {
    SharedPreferencesStorePlatform.instance = FailingStore();
    final repo = PortfolioRepositoryImpl(
      localStore: LocalStore(prefs: await SharedPreferences.getInstance()),
    );
    await expectLater(
      repo.placeBuyOrder(symbol: 'TCS', quantity: 10, pricePaise: 100000),
      throwsA(isA<PersistenceException>()),
    );
    final snap = await repo.getSnapshot();
    expect(snap.wallet.balancePaise, 100000000);
    expect(snap.holdings, isEmpty);
    expect(snap.orders, isEmpty);
  });

  test('a failed watchlist save throws and keeps the old list', () async {
    SharedPreferencesStorePlatform.instance = FailingStore({
      'flutter.${LocalStore.watchlistsKey}': jsonEncode({
        'watchlists': [
          {
            'id': 'w1',
            'name': 'Main',
            'symbols': ['TCS'],
          },
        ],
      }),
    });
    final repo = WatchlistRepositoryImpl(
      localStore: LocalStore(prefs: await SharedPreferences.getInstance()),
    );
    expect((await repo.getWatchlists()).single.symbols, ['TCS']);
    await expectLater(
      repo.addStock('w1', 'ITC'),
      throwsA(isA<PersistenceException>()),
    );
    expect((await repo.getWatchlists()).single.symbols, ['TCS']);
  });

  test(
    'unreadable portfolio data is backed up before defaults are used',
    () async {
      SharedPreferences.setMockInitialValues({
        LocalStore.portfolioKey: '{not json',
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = PortfolioRepositoryImpl(
        localStore: LocalStore(prefs: prefs),
      );
      expect(((await repo.getSnapshot()).wallet).balancePaise, 100000000);
      expect(
        prefs.getString('${LocalStore.portfolioKey}_unreadable'),
        '{not json',
      );
    },
  );
}
