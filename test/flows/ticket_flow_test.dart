import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:trading_app/features/trading/presentation/order_confirmation_page.dart';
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

  testWidgets('Buy from ticket -> confirmation -> holding appears', (
    tester,
  ) async {
    PriceFeed.instance.pause();
    PriceFeed.instance.reset();
    SharedPreferences.setMockInitialValues({});
    final store = LocalStore(prefs: await SharedPreferences.getInstance());
    final portfolioRepo = PortfolioRepositoryImpl(localStore: store);
    await tester.pumpWidget(
      MyApp(
        marketFeed: PriceFeed.instance,
        feedControls: PriceFeed.instance,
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
    final holdings = await portfolioRepo.getHoldings();
    expect(holdings.single.symbol, 'TCS');
    expect(holdings.single.quantity, 1);
    expect(holdings.single.totalCostPaise, 412050); // seed LTP, exact paise
    final wallet = await portfolioRepo.getWallet();
    expect(wallet.balancePaise, 100000000 - 412050);
  });
}
