import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository_impl.dart';

void main() {
  test('backoff doubles and caps at 2 s', () {
    expect([0, 1, 2, 3, 4, 9].map((a) => PriceFeed.backoff(a).inMilliseconds), [
      250,
      500,
      1000,
      2000,
      2000,
      2000,
    ]);
  });

  testWidgets('disconnect: no ticks, retries with backoff, then live again', (
    tester,
  ) async {
    final feed = PriceFeed(ticksPerSecPerStock: 5, autoStart: true);
    addTearDown(feed.dispose);
    feed.simulateDisconnect(outage: const Duration(seconds: 3));
    expect(feed.connection.value, FeedConnection.reconnecting);

    final before = feed.ticksGenerated;
    await tester.pump(const Duration(seconds: 2));
    expect(feed.ticksGenerated, before, reason: 'no prices while down');
    expect(feed.connection.value, FeedConnection.reconnecting);

    await tester.pump(const Duration(seconds: 3));
    expect(feed.connection.value, FeedConnection.live);
    expect(feed.reconnectAttempts, greaterThanOrEqualTo(4));
    await tester.pump(const Duration(milliseconds: 500));
    expect(feed.ticksGenerated, greaterThan(before), reason: 'ticking again');
  });

  testWidgets('UI shows RECONNECTING + banner and blocks orders until live', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = LocalStore(prefs: await SharedPreferences.getInstance());
    final feed = PriceFeed();
    addTearDown(feed.dispose);
    await tester.pumpWidget(
      MyApp(
        marketFeed: feed,
        feedControls: feed,
        watchlistRepository: WatchlistRepositoryImpl(localStore: store),
        portfolioRepository: PortfolioRepositoryImpl(localStore: store),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('LIVE'), findsOneWidget);

    // Through the real debug sheet button.
    await tester.tap(find.byIcon(Icons.tune).first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('simulate_disconnect')),
    );
    await tester.tap(find.byKey(const ValueKey('simulate_disconnect')));
    await tester.pump(); // sheet closes, state flips
    await tester.pump(const Duration(milliseconds: 400)); // banner animates in
    expect(find.text('RECONNECTING'), findsOneWidget);
    expect(find.textContaining('Connection lost'), findsOneWidget);

    await tester.tap(find.text('TCS').first);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('Waiting for live prices'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(find.textContaining('Waiting for live prices'), findsNothing);
    Navigator.of(tester.element(find.text('CONFIRM BUY ORDER'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('LIVE'), findsOneWidget);
    expect(find.textContaining('Connection lost'), findsNothing);
  });
}
