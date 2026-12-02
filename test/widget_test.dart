import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paise_trade/app/app.dart';
import 'package:paise_trade/features/market/data/mock_price_feed.dart';
import 'package:paise_trade/core/storage/local_store.dart';
import 'package:paise_trade/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:paise_trade/features/watchlist/data/watchlist_repository_impl.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'App renders PaiseTrade and navigates to Watchlists & Portfolio',
    (WidgetTester tester) async {
      final feed = MockPriceFeed();

      addTearDown(feed.dispose);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final localStore = LocalStore(prefs: prefs);
      final watchlistRepo = WatchlistRepositoryImpl(localStore: localStore);
      final portfolioRepo = PortfolioRepositoryImpl(localStore: localStore);

      await tester.pumpWidget(
        MyApp(
          marketFeed: feed,
          feedControls: feed,
          watchlistRepository: watchlistRepo,
          portfolioRepository: portfolioRepo,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('PaiseTrade'), findsOneWidget);

      // Tap Watchlist navigation tab
      await tester.tap(find.text('Watchlist'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Watchlists'), findsOneWidget);
      expect(find.text('Main Watchlist'), findsOneWidget);

      // Tap Portfolio navigation tab
      await tester.tap(find.text('Portfolio'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Holdings & Portfolio'), findsOneWidget);

      // Tap Orders navigation tab
      await tester.tap(find.text('Orders'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Order History'), findsOneWidget);
    },
  );
}
