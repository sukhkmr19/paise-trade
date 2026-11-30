import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/market/presentation/quote_tile.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:trading_app/features/portfolio/presentation/portfolio_cubit.dart';
import 'package:trading_app/features/trading/presentation/buy_sell_ticket_page.dart';

Widget host(PriceFeed feed, Widget child, {PortfolioCubit? cubit}) {
  Widget app = MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
  if (cubit != null) app = BlocProvider.value(value: cubit, child: app);
  return RepositoryProvider<MarketFeed>.value(value: feed, child: app);
}

void main() {
  testWidgets('#17 a tick does not rebuild the static symbol/name part', (
    tester,
  ) async {
    final feed = PriceFeed.custom();
    await tester.pumpWidget(host(feed, const QuoteTile(symbol: 'TCS')));
    final nameBefore = tester.element(
      find.text('Tata Consultancy Services Ltd'),
    );
    final priceBefore = find.text('₹4,120.50');
    expect(priceBefore, findsOneWidget);

    feed.generateNextTickForSymbol('TCS');
    feed.flush();
    await tester.pump();

    // Same element, and its widget was not rebuilt (identical instance).
    final nameAfter = tester.element(
      find.text('Tata Consultancy Services Ltd'),
    );
    expect(identical(nameBefore, nameAfter), isTrue);
    expect(identical(nameBefore.widget, nameAfter.widget), isTrue);
    expect(feed.latest('TCS').seq, 1);
    feed.dispose();
  });

  testWidgets(
    '#75 each quote row has one spoken label with price and direction',
    (tester) async {
      final feed = PriceFeed.custom();
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(host(feed, const QuoteTile(symbol: 'INFY')));
      expect(
        find.bySemanticsLabel(
          RegExp(r'^INFY, Infosys Ltd, ₹1,865.20, up 0.00 percent$'),
        ),
        findsOneWidget,
      );
      handle.dispose();
      feed.dispose();
    },
  );

  testWidgets('#29 typing quantity updates the order value without setState', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final cubit = PortfolioCubit(
      repository: PortfolioRepositoryImpl(
        localStore: LocalStore(prefs: await SharedPreferences.getInstance()),
      ),
    );
    await cubit.loadPortfolio();
    final feed = PriceFeed.custom();
    await tester.pumpWidget(
      host(feed, const BuySellTicketPage(symbol: 'ITC'), cubit: cubit),
    );
    await tester.enterText(find.byType(TextField), '10');
    await tester.pump();
    expect(find.text('₹4,681.50'), findsOneWidget); // 10 x 468.15

    // And a price tick updates it live.
    feed.updateQuote(
      feed.latest('ITC').copyWith(ltpPaise: 50000, seq: 9, dir: 1),
    );
    await tester.pump();
    expect(find.text('₹5,000.00'), findsOneWidget);
    feed.dispose();
  });
}
