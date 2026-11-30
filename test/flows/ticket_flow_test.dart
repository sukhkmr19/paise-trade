import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository_impl.dart';

void main() {
  testWidgets('Tapping a market row opens the Buy/Sell ticket for that stock', (
    tester,
  ) async {
    PriceFeed.instance.pause();
    SharedPreferences.setMockInitialValues({});
    final store = LocalStore(prefs: await SharedPreferences.getInstance());
    await tester.pumpWidget(
      MyApp(
        marketFeed: PriceFeed.instance,
        feedControls: PriceFeed.instance,
        watchlistRepository: WatchlistRepositoryImpl(localStore: store),
        portfolioRepository: PortfolioRepositoryImpl(localStore: store),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('RELIANCE').first);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Reliance Industries Ltd'), findsWidgets);
  });
}
