// ignore_for_file: deprecated_member_use

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository_impl.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'App renders ApexTrader and navigates to Watchlists & Portfolio',
    (WidgetTester tester) async {
      final feed = PriceFeed.custom();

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

      expect(find.text('ApexTrader'), findsOneWidget);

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
