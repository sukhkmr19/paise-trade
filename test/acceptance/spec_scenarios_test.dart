// Acceptance tests: one test per "Expected scenario" in the assignment spec,
// driven through the real app (MyApp), not individual widgets.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paise_trade/app/app.dart';
import 'package:paise_trade/core/constants.dart';
import 'package:paise_trade/core/money.dart';
import 'package:paise_trade/core/storage/local_store.dart';
import 'package:paise_trade/features/market/data/mock_price_feed.dart';
import 'package:paise_trade/features/market/presentation/flash_cell.dart';
import 'package:paise_trade/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:paise_trade/features/watchlist/data/watchlist_repository_impl.dart';

class TestApp {
  final MockPriceFeed feed;
  final LocalStore store;
  final PortfolioRepositoryImpl portfolio;
  final WatchlistRepositoryImpl watchlists;
  TestApp(this.feed, this.store)
    : portfolio = PortfolioRepositoryImpl(localStore: store),
      watchlists = WatchlistRepositoryImpl(localStore: store);
}

/// Boots the app. Prefs are NOT reset, so calling boot() twice in one test
/// simulates an app restart on the same device storage.
Future<TestApp> boot(WidgetTester tester) async {
  final feed = MockPriceFeed();
  addTearDown(feed.dispose);
  final app = TestApp(
    feed,
    LocalStore(prefs: await SharedPreferences.getInstance()),
  );
  await tester.pumpWidget(const SizedBox()); // drop any previous app
  await tester.pumpWidget(
    MyApp(
      marketFeed: feed,
      feedControls: feed,
      watchlistRepository: app.watchlists,
      portfolioRepository: app.portfolio,
    ),
  );
  await tester.pumpAndSettle();
  return app;
}

Future<void> tab(WidgetTester tester, String name) async {
  await tester.tap(find.text(name).last);
  await tester.pumpAndSettle();
}

String price(MockPriceFeed f, String s) =>
    PaiseMoney.fromPaise(f.latest(s).ltpPaise).format();

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Feature 1: Watchlist', () {
    testWidgets('restart restores saved watchlists and their stocks', (
      tester,
    ) async {
      var app = await boot(tester);
      await app.watchlists.addWatchlist('Pharma');
      final id = (await app.watchlists.getWatchlists()).last.id;
      await app.watchlists.addStock(id, 'ITC');

      app = await boot(tester); // restart
      await tab(tester, 'Watchlist');
      await tester.tap(find.text('Pharma'));
      await tester.pumpAndSettle();
      expect(find.text('ITC'), findsOneWidget);
    });

    testWidgets('after a reorder each row still shows its own live price', (
      tester,
    ) async {
      var app = await boot(tester);
      final id = (await app.watchlists.getWatchlists()).first.id;
      // Main Watchlist: RELIANCE, TCS, INFY, HDFCBANK -> move RELIANCE last.
      await app.watchlists.reorderStocks(id, 0, 4);
      app = await boot(tester);
      app.feed.updateQuote(
        app.feed.latest('RELIANCE').copyWith(ltpPaise: 300000, seq: 5, dir: 1),
      );
      app.feed.updateQuote(
        app.feed.latest('TCS').copyWith(ltpPaise: 400000, seq: 5, dir: -1),
      );
      await tab(tester, 'Watchlist');

      Finder rowOf(String s) => find.ancestor(
        of: find.text(s),
        matching: find.byKey(ValueKey('stock_row_$s')),
      );
      expect(
        find.descendant(
          of: rowOf('RELIANCE'),
          matching: find.text('₹3,000.00'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: rowOf('TCS'), matching: find.text('₹4,000.00')),
        findsOneWidget,
      );
    });

    testWidgets('a removed stock is gone, also after restart', (tester) async {
      await boot(tester);
      await tab(tester, 'Watchlist');
      await tester.drag(find.text('INFY'), const Offset(-500, 0));
      await tester.pumpAndSettle();
      expect(find.text('INFY'), findsNothing);

      await boot(tester);
      await tab(tester, 'Watchlist');
      expect(find.text('INFY'), findsNothing);
    });

    testWidgets('the same stock in two watchlists shows identical prices', (
      tester,
    ) async {
      final app = await boot(tester);
      app.feed.updateQuote(
        app.feed.latest('HDFCBANK').copyWith(ltpPaise: 177777, seq: 3, dir: 1),
      );
      await tab(tester, 'Watchlist');
      expect(find.text('₹1,777.77'), findsOneWidget); // Main Watchlist
      await tester.tap(find.text('Banking'));
      await tester.pumpAndSettle();
      expect(find.text('₹1,777.77'), findsOneWidget); // Banking
    });

    testWidgets('an empty watchlist shows an empty state', (tester) async {
      final app = await boot(tester);
      await app.watchlists.addWatchlist('Empty one');
      await boot(tester);
      await tab(tester, 'Watchlist');
      await tester.tap(find.text('Empty one'));
      await tester.pumpAndSettle();
      expect(
        find.text('Add stocks to follow their live prices here.'),
        findsOneWidget,
      );
    });

    testWidgets('tapping a watchlist row opens the ticket for that stock', (
      tester,
    ) async {
      await boot(tester);
      await tab(tester, 'Watchlist');
      await tester.tap(find.text('TCS'));
      await tester.pumpAndSettle();
      expect(find.text('CONFIRM BUY ORDER'), findsOneWidget);
      expect(find.text('Tata Consultancy Services Ltd'), findsWidgets);
    });
  });

  group('Feature 2: Live prices', () {
    testWidgets('up and down ticks flash in different colours', (tester) async {
      final app = await boot(tester);
      Color tint() => tester
          .state<FlashCellState>(
            find
                .descendant(
                  of: find.byKey(const ValueKey('SBIN')),
                  matching: find.byType(FlashCell),
                )
                .first,
          )
          .currentColor;
      final q = app.feed.latest('SBIN');
      app.feed.updateQuote(
        q.copyWith(ltpPaise: q.ltpPaise + 5, seq: 1, dir: 1),
      );
      await tester.pump(const Duration(milliseconds: 10));
      final up = tint();
      await tester.pumpAndSettle();
      app.feed.updateQuote(
        q.copyWith(ltpPaise: q.ltpPaise - 5, seq: 2, dir: -1),
      );
      await tester.pump(const Duration(milliseconds: 10));
      final down = tint();
      expect(up.g, greaterThan(up.r), reason: 'up flash is green-ish');
      expect(down.r, greaterThan(down.g), reason: 'down flash is red-ish');
      // The price itself gets a background flash too, not just the arrow.
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('SBIN')),
          matching: find.byType(FlashHighlight),
        ),
        findsOneWidget,
      );
    });

    testWidgets('leaving and returning to Market shows current prices', (
      tester,
    ) async {
      final app = await boot(tester);
      await tab(tester, 'Orders');
      for (var i = 0; i < 25; i++) {
        app.feed.generateNextTickForSymbol('RELIANCE');
      }
      app.feed.flush();
      await tab(tester, 'Market');
      expect(find.text(price(app.feed, 'RELIANCE')), findsOneWidget);
    });

    testWidgets('stress: 20 ticks/s per stock for 2 s keeps the UI healthy', (
      tester,
    ) async {
      final app = await boot(tester);
      app.feed.ticksPerSecPerStock = 20;
      app.feed.start();
      await tester.pump(const Duration(seconds: 2));
      app.feed.pause();
      final ticks = AppConstants.symbols.fold(
        0,
        (sum, s) => sum + app.feed.latest(s).seq,
      );
      expect(ticks, greaterThanOrEqualTo(390));
      expect(tester.takeException(), isNull);
    });
  });

  group('Feature 3: Ticket', () {
    Future<void> openTicket(WidgetTester tester, String symbol) async {
      await tester.tap(find.text(symbol).first);
      await tester.pumpAndSettle();
    }

    bool confirmEnabled(WidgetTester tester) => tester
        .widget<ElevatedButton>(
          find.ancestor(
            of: find.textContaining('CONFIRM'),
            matching: find.byType(ElevatedButton),
          ),
        )
        .enabled;

    testWidgets('order value above balance blocks submit with a clear error', (
      tester,
    ) async {
      await boot(tester);
      await openTicket(tester, 'TCS');
      await tester.enterText(find.byType(TextField), '1000');
      await tester.pump();
      expect(
        find.textContaining('Insufficient wallet balance'),
        findsOneWidget,
      );
      expect(confirmEnabled(tester), isFalse);
    });

    testWidgets('selling more than held is blocked', (tester) async {
      final app = await boot(tester);
      await app.portfolio.placeBuyOrder(
        symbol: 'ITC',
        quantity: 2,
        pricePaise: 46815,
      );
      await boot(tester);
      await tab(tester, 'Portfolio'); // ITC is below the fold on Market
      await openTicket(tester, 'ITC');
      await tester.tap(find.text('SELL'));
      await tester.enterText(find.byType(TextField), '3');
      await tester.pump();
      expect(find.textContaining('Cannot sell more than held'), findsOneWidget);
      expect(confirmEnabled(tester), isFalse);
    });

    testWidgets(
      'zero, negative and fractional quantities cannot be submitted',
      (tester) async {
        await boot(tester);
        await openTicket(tester, 'INFY');
        for (final input in ['0', '-5', '1.5', '']) {
          await tester.enterText(find.byType(TextField), input);
          await tester.pump();
          final text = tester
              .widget<TextField>(find.byType(TextField))
              .controller!
              .text;
          // Digits-only input: '-' and '.' never reach the field.
          expect(RegExp(r'^\d*$').hasMatch(text), isTrue, reason: input);
          if (input != '1.5' && input != '-5') {
            expect(confirmEnabled(tester), isFalse, reason: input);
          }
        }
      },
    );
  });

  group('Feature 4: Holdings', () {
    testWidgets('selling the whole position removes the holding', (
      tester,
    ) async {
      final app = await boot(tester);
      await app.portfolio.placeBuyOrder(
        symbol: 'AXISBANK',
        quantity: 3,
        pricePaise: 117560,
      );
      await boot(tester);
      await tab(tester, 'Portfolio');
      expect(find.text('AXISBANK'), findsOneWidget);
      await tester.tap(find.text('AXISBANK'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SELL'));
      await tester.enterText(find.byType(TextField), '3');
      await tester.pump();
      await tester.tap(find.text('CONFIRM SELL ORDER'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.text('No Holdings Yet'), findsOneWidget);
    });

    testWidgets('all 10 held: ticks keep updating without errors', (
      tester,
    ) async {
      final app = await boot(tester);
      for (final s in AppConstants.symbols) {
        await app.portfolio.placeBuyOrder(
          symbol: s,
          quantity: 1,
          pricePaise: app.feed.latest(s).ltpPaise,
        );
      }
      final restarted = await boot(tester);
      await tab(tester, 'Portfolio');
      restarted.feed
        ..ticksPerSecPerStock = 10
        ..start();
      await tester.pump(const Duration(seconds: 1));
      restarted.feed.pause();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('10 POSITIONS'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
