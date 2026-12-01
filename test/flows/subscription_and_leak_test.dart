import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository_impl.dart';

Future<MockPriceFeed> boot(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({});
  final store = LocalStore(prefs: await SharedPreferences.getInstance());
  final feed = MockPriceFeed();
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
  return feed;
}

/// A tick on a symbol only requests a frame while some widget listens to it,
/// so a scheduled frame callback means "someone is still subscribed".
Future<bool> isWatched(
  WidgetTester tester,
  MockPriceFeed feed,
  String s,
) async {
  feed.generateNextTickForSymbol(s);
  final watched = SchedulerBinding.instance.transientCallbackCount > 0;
  await tester.pumpAndSettle();
  return watched;
}

void main() {
  testWidgets('hidden tabs stop listening; visible tab listens again', (
    tester,
  ) async {
    final feed = await boot(tester);
    expect(await isWatched(tester, feed, 'RELIANCE'), isTrue);

    await tester.tap(find.text('Orders').last);
    await tester.pumpAndSettle();
    expect(
      await isWatched(tester, feed, 'RELIANCE'),
      isFalse,
      reason: 'Market and Watchlist are hidden: no live listeners',
    );

    await tester.tap(find.text('Market').last);
    await tester.pumpAndSettle();
    expect(await isWatched(tester, feed, 'RELIANCE'), isTrue);
  });

  testWidgets('a hidden row shows the current price when it comes back', (
    tester,
  ) async {
    final feed = await boot(tester);
    await tester.tap(find.text('Orders').last);
    await tester.pumpAndSettle();
    feed.updateQuote(
      feed.latest('RELIANCE').copyWith(ltpPaise: 312345, seq: 7, dir: 1),
    );
    await tester.tap(find.text('Market').last);
    await tester.pumpAndSettle();
    expect(find.text('₹3,123.45'), findsOneWidget);
  });

  testWidgets('opening and closing the ticket 30 times leaks no listeners', (
    tester,
  ) async {
    final feed = await boot(tester);
    for (var i = 0; i < 30; i++) {
      await tester.tap(find.text('TCS').first);
      await tester.pumpAndSettle();
      Navigator.of(tester.element(find.text('CONFIRM BUY ORDER'))).pop();
      await tester.pumpAndSettle();
    }
    // With the market hidden, any leftover ticket listener would still
    // be subscribed to TCS.
    await tester.tap(find.text('Orders').last);
    await tester.pumpAndSettle();
    expect(await isWatched(tester, feed, 'TCS'), isFalse);
  });
}
