import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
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

class TestSecureStorage extends FlutterSecureStorage {
  const TestSecureStorage();

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => null;

  @override
  Future<void> write({
    required String key,
    required String? value,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {}

  @override
  Future<void> delete({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    MacOsOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalStore localStore;
  late PortfolioRepositoryImpl repository;
  late PortfolioCubit portfolioCubit;

  setUp(() async {
    PriceFeed.instance.pause();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    localStore = LocalStore(
      prefs: prefs,
      secureStorage: const TestSecureStorage(),
    );
    repository = PortfolioRepositoryImpl(localStore: localStore);
    portfolioCubit = PortfolioCubit(repository: repository);
  });

  tearDown(() {
    portfolioCubit.close();
  });

  Widget createWidgetUnderTest(Widget child) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<MarketFeed>.value(value: PriceFeed.instance),
        RepositoryProvider<FeedSimulationControls>.value(
          value: PriceFeed.instance,
        ),
      ],
      child: MaterialApp(
        locale: const Locale('en', 'IN'),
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
    await repository.getWallet(); // ensure store initialized
    await portfolioCubit.loadPortfolio();

    await tester.pumpWidget(createWidgetUnderTest(const HoldingsPage()));
    await tester.pump();

    expect(find.text('No Holdings Yet'), findsOneWidget);
  });

  testWidgets('OrdersPage displays empty state when order history is empty', (
    tester,
  ) async {
    await repository.getWallet();
    await portfolioCubit.loadPortfolio();

    await tester.pumpWidget(createWidgetUnderTest(const OrdersPage()));
    await tester.pump();

    expect(find.text('No Orders Placed Yet'), findsOneWidget);
  });

  testWidgets(
    'BuySellTicketPage allows placing Buy order and updating holdings/orders',
    (tester) async {
      await repository.getWallet();
      await portfolioCubit.loadPortfolio();

      await tester.pumpWidget(
        createWidgetUnderTest(const BuySellTicketPage(symbol: 'RELIANCE')),
      );
      await tester.pump();

      expect(find.text('RELIANCE'), findsWidgets);
      expect(find.text('CONFIRM BUY ORDER'), findsOneWidget);

      // Tap submit buy order
      await tester.tap(find.text('CONFIRM BUY ORDER'));
      await tester.pump();

      // Verify executed state in cubit
      expect(portfolioCubit.state.holdings.length, equals(1));
      expect(portfolioCubit.state.holdings.first.symbol, equals('RELIANCE'));
      expect(portfolioCubit.state.orders.length, equals(1));
      expect(portfolioCubit.state.orders.first.side, equals(OrderSide.buy));
    },
  );
}
