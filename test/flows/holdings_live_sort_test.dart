import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository_impl.dart';

void main() {
  testWidgets(
    'Holdings sorted by P&L reorder live when a row crosses loss->gain',
    (tester) async {
      final feed = PriceFeed.instance
        ..pause()
        ..reset();
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(prefs: await SharedPreferences.getInstance());
      final repo = PortfolioRepositoryImpl(localStore: store);
      await repo.placeBuyOrder(symbol: 'TCS', quantity: 1, pricePaise: 412050);
      await repo.placeBuyOrder(symbol: 'INFY', quantity: 1, pricePaise: 186520);

      await tester.pumpWidget(
        MyApp(
          marketFeed: feed,
          feedControls: feed,
          watchlistRepository: WatchlistRepositoryImpl(localStore: store),
          portfolioRepository: repo,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Portfolio'));
      await tester.pump(const Duration(milliseconds: 300));

      void price(String s, int ltp, int prev) => feed.updateQuote(
        Quote(symbol: s, ltpPaise: ltp, prevClosePaise: prev, seq: 99, dir: 1),
      );

      // TCS in profit, INFY in loss -> TCS first.
      price('TCS', 413050, 412050);
      price('INFY', 185520, 186520);
      await tester.pump(const Duration(milliseconds: 450));
      double y(String s) => tester.getTopLeft(find.text(s).last).dy;
      expect(y('TCS') < y('INFY'), isTrue);

      // INFY crosses to a bigger gain -> must move above TCS.
      price('INFY', 196520, 186520);
      await tester.pump(const Duration(milliseconds: 450));
      expect(y('INFY') < y('TCS'), isTrue);

      feed.reset();
    },
  );
}
