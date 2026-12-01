import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/presentation/holdings_page.dart';
import 'package:trading_app/features/portfolio/presentation/orders_page.dart';
import 'package:trading_app/features/portfolio/presentation/portfolio_cubit.dart';
import 'package:trading_app/features/trading/presentation/buy_sell_ticket_page.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalStore localStore;
  late PortfolioRepositoryImpl repository;
  late PortfolioCubit portfolioCubit;

  late MockPriceFeed feed;
  tearDown(() => feed.dispose());

  setUp(() async {
    feed = MockPriceFeed();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    localStore = LocalStore(prefs: prefs);
    repository = PortfolioRepositoryImpl(localStore: localStore);
    portfolioCubit = PortfolioCubit(repository: repository);
  });

  tearDown(() async {
    await portfolioCubit.close();
  });

  Widget createWidgetUnderTest(Widget child) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<MarketFeed>.value(value: feed),
        RepositoryProvider<FeedSimulationControls>.value(value: feed),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(
          body: BlocProvider<PortfolioCubit>.value(
            value: portfolioCubit,
            child: child,
          ),
        ),
      ),
    );
  }

  testWidgets('HoldingsPage displays empty state when portfolio is empty', (
    tester,
  ) async {
    (await repository.getSnapshot()).wallet; // ensure store initialized
    await portfolioCubit.loadPortfolio();

    await tester.pumpWidget(createWidgetUnderTest(const HoldingsPage()));
    await tester.pump();

    expect(find.text('No Holdings Yet'), findsOneWidget);
  });

  testWidgets('OrdersPage displays empty state when order history is empty', (
    tester,
  ) async {
    (await repository.getSnapshot()).wallet;
    await portfolioCubit.loadPortfolio();

    await tester.pumpWidget(createWidgetUnderTest(const OrdersPage()));
    await tester.pump();

    expect(find.text('No Orders Placed Yet'), findsOneWidget);
  });

  testWidgets(
    'BuySellTicketPage allows placing Buy order and updating holdings/orders',
    (tester) async {
      (await repository.getSnapshot()).wallet;
      await portfolioCubit.loadPortfolio();

      await tester.pumpWidget(
        createWidgetUnderTest(const BuySellTicketPage(symbol: 'RELIANCE')),
      );
      await tester.pump();

      expect(find.text('RELIANCE'), findsWidgets);
      expect(find.text('CONFIRM BUY ORDER'), findsOneWidget);

      // Tap submit buy order
      await tester.tap(find.text('CONFIRM BUY ORDER'));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }

      // Verify executed state in cubit
      expect(portfolioCubit.state.holdings.length, equals(1));
      expect(portfolioCubit.state.holdings.first.symbol, equals('RELIANCE'));
      expect(portfolioCubit.state.orders.length, equals(1));
      expect(portfolioCubit.state.orders.first.side, equals(OrderSide.buy));
    },
  );
}
