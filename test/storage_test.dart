import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/storage/local_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocalStore Tests', () {
    late LocalStore store;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      store = LocalStore(prefs: prefs);
    });

    test('Loads default watchlists fallback when empty', () async {
      final watchlists = await store.loadWatchlists();
      expect(watchlists, contains('Watchlist 1'));
      expect(watchlists['Watchlist 1'], contains('RELIANCE'));
    });

    test('Saves and loads watchlists successfully', () async {
      final customWatchlists = {
        'My Tech Stocks': ['TCS', 'INFY'],
        'Banking': ['HDFCBANK', 'ICICIBANK', 'SBIN'],
      };

      final saved = await store.saveWatchLists(customWatchlists);
      expect(saved, isTrue);

      final loaded = await store.loadWatchlists();
      expect(loaded['My Tech Stocks'], equals(['TCS', 'INFY']));
      expect(loaded['Banking'], equals(['HDFCBANK', 'ICICIBANK', 'SBIN']));
    });

    test('Loads default portfolio fallback when empty', () async {
      final portfolio = await store.loadPortfolio();
      expect(portfolio['balancePaise'], equals(100000000));
      expect(portfolio['holdings'], isEmpty);
      expect(portfolio['orders'], isEmpty);
    });

    test('Saves and loads portfolio successfully', () async {
      final portfolioData = {
        'walletPaise': 95000000,
        'holdings': [
          {'symbol': 'RELIANCE', 'qty': 10, 'avgPricePaise': 290000},
        ],
        'orders': [
          {'id': 'ord_1', 'symbol': 'RELIANCE', 'qty': 10, 'type': 'BUY'},
        ],
      };

      final saved = await store.savePortfolio(portfolioData);
      expect(saved, isTrue);

      final loaded = await store.loadPortfolio();
      expect(loaded['walletPaise'], equals(95000000));
      expect(loaded['holdings'].length, equals(1));
      expect(loaded['orders'].length, equals(1));
    });

    test('clearAll clears versioned keys', () async {
      await store.saveWatchLists({
        'Watchlist 1': ['TCS'],
      });
      await store.savePortfolio({'balancePaise': 500000});

      await store.clearAll();

      final watchlists = await store.loadWatchlists();
      // Should fall back to default
      expect(watchlists['Watchlist 1'], contains('RELIANCE'));

      final portfolio = await store.loadPortfolio();
      expect(portfolio['balancePaise'], equals(100000000));
    });
  });
}
