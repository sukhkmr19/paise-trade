import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paise_trade/app/app.dart';
import 'package:paise_trade/core/storage/local_store.dart';
import 'package:paise_trade/features/market/data/mock_price_feed.dart';
import 'package:paise_trade/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:paise_trade/features/trading/presentation/order_confirmation_page.dart';
import 'package:paise_trade/features/watchlist/data/watchlist_repository_impl.dart';

void main() {
  testWidgets('Tapping a market row opens the Buy/Sell ticket for that stock', (
    tester,
  ) async {
    final feed = MockPriceFeed();

    addTearDown(feed.dispose);
    SharedPreferences.setMockInitialValues({});
    final store = LocalStore(prefs: await SharedPreferences.getInstance());
    await tester.pumpWidget(
      MyApp(
        marketFeed: feed,
        feedControls: feed,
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

  testWidgets('Buy from ticket -> confirmation -> holding appears', (
    tester,
  ) async {
    final feed = MockPriceFeed();

    addTearDown(feed.dispose);
    SharedPreferences.setMockInitialValues({});
    final store = LocalStore(prefs: await SharedPreferences.getInstance());
    final portfolioRepo = PortfolioRepositoryImpl(localStore: store);
    await tester.pumpWidget(
      MyApp(
        marketFeed: feed,
        feedControls: feed,
        watchlistRepository: WatchlistRepositoryImpl(localStore: store),
        portfolioRepository: portfolioRepo,
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('TCS').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONFIRM BUY ORDER'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(OrderConfirmationPage), findsOneWidget);
    final holdings = (await portfolioRepo.getSnapshot()).holdings;
    expect(holdings.single.symbol, 'TCS');
    expect(holdings.single.quantity, 1);
    expect(holdings.single.totalCostPaise, 412050); // seed LTP, exact paise
    final wallet = (await portfolioRepo.getSnapshot()).wallet;
    expect(wallet.balancePaise, 100000000 - 412050);
  });
}
