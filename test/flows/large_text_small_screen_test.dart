import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository_impl.dart';

/// every screen at 320x568 with 200% text must not overflow.
void main() {
  for (final scale in [1.0, 1.5, 2.0]) {
    testWidgets('no overflow on a 320x568 screen at ${scale}x text', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final feed = MockPriceFeed();
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(prefs: await SharedPreferences.getInstance());
      final repo = PortfolioRepositoryImpl(localStore: store);
      await repo.placeBuyOrder(
        symbol: 'BHARTIARTL',
        quantity: 999999,
        pricePaise: 50,
      );
      await repo.placeBuyOrder(
        symbol: 'ICICIBANK',
        quantity: 7,
        pricePaise: 128875,
      );

      await tester.pumpWidget(
        MyApp(
          marketFeed: feed,
          feedControls: feed,
          watchlistRepository: WatchlistRepositoryImpl(localStore: store),
          portfolioRepository: repo,
        ),
      );
      Future<void> settle(String where) async {
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: where);
      }

      await settle('market');
      await tester.tap(find.byKey(const ValueKey('profile_avatar_btn')).first);
      await settle('profile');
      await tester.pageBack();
      await settle('profile closed');
      await tester.tap(find.byIcon(Icons.tune).first);
      await settle('debug sheet');
      await tester.tap(find.byTooltip('Done').last);
      await settle('debug sheet closed');
      for (final tab in ['Watchlist', 'Portfolio', 'Orders']) {
        await tester.tap(find.text(tab).last);
        await settle(tab);
        if (tab == 'Watchlist') {
          await tester.tap(find.byKey(const ValueKey('add_stocks_fab')));
          await settle('stock picker');
          await tester.tap(find.byTooltip('Done').last);
          await settle('picker closed');
          await tester.tap(find.byTooltip('Create Watchlist'));
          await settle('create dialog');
          await tester.tap(find.text('Cancel'));
          await settle('dialog closed');
        }
      }
      await tester.tap(find.text('Portfolio').last);
      await settle('portfolio again');
      // Scroll the holdings list until the ICICIBANK row is on screen.
      for (
        var i = 0;
        i < 10 && find.text('ICICIBANK').hitTestable().evaluate().isEmpty;
        i++
      ) {
        await tester.dragFrom(const Offset(160, 400), const Offset(0, -150));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('ICICIBANK').hitTestable().first);
      await settle('ticket');
      // At large text the field is below the fold of the lazily built sheet.
      final sheetList = find
          .descendant(
            of: find.byType(DraggableScrollableSheet),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.byType(TextField),
        120,
        scrollable: sheetList,
      );
      await tester.enterText(find.byType(TextField).first, '9999999');
      await settle('ticket error');
      await tester.enterText(find.byType(TextField).first, '1');
      await settle('ticket ok');
      final confirm = find.text('CONFIRM BUY ORDER');
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await settle('confirmation');
      feed.dispose();
    });
  }
}
