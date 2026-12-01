import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_theme.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/market/presentation/flash_cell.dart';
import 'package:trading_app/features/market/presentation/quote_tile.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/presentation/portfolio_cubit.dart';
import 'package:trading_app/features/trading/presentation/buy_sell_ticket_page.dart';
import 'package:trading_app/features/trading/presentation/order_confirmation_page.dart';

Widget host(PriceFeed feed, Widget child, {PortfolioCubit? cubit}) {
  Widget app = MaterialApp(
    theme: AppTheme.dark(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  );
  if (cubit != null) app = BlocProvider.value(value: cubit, child: app);
  return RepositoryProvider<MarketFeed>.value(value: feed, child: app);
}

void main() {
  testWidgets('a tick does not rebuild the static symbol/name part', (
    tester,
  ) async {
    final feed = PriceFeed();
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

  testWidgets('each quote row has one spoken label with price and direction', (
    tester,
  ) async {
    final feed = PriceFeed();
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
  });

  testWidgets('typing quantity updates the order value without setState', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final cubit = PortfolioCubit(
      repository: PortfolioRepositoryImpl(
        localStore: LocalStore(prefs: await SharedPreferences.getInstance()),
      ),
    );
    await cubit.loadPortfolio();
    final feed = PriceFeed();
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

  testWidgets('OrderConfirmationPage aligns receipt values flush right', (
    tester,
  ) async {
    final feed = PriceFeed();
    addTearDown(feed.dispose);
    final order = Order(
      id: 'ord-1',
      symbol: 'TCS',
      side: OrderSide.buy,
      quantity: 1,
      pricePaise: 405000,
      timestamp: DateTime(2026, 12, 1, 10, 30),
    );
    await tester.pumpWidget(
      host(
        feed,
        OrderConfirmationPage(
          order: order,
          updatedWalletBalancePaise: 99595000,
        ),
      ),
    );
    final ltpRight = tester.getTopRight(find.text('₹4,050.00').last).dx;
    final balRight = tester.getTopRight(find.text('₹9,95,950.00')).dx;
    final idRight = tester.getTopRight(find.text('ord-1')).dx;
    expect(ltpRight, closeTo(balRight, 0.5));
    expect(balRight, closeTo(idRight, 0.5));
  });

  testWidgets('QuoteTile with flash: false omits FlashCell', (tester) async {
    final feed = PriceFeed();
    addTearDown(feed.dispose);
    await tester.pumpWidget(
      host(feed, const QuoteTile(symbol: 'TCS', flash: false)),
    );
    expect(find.byType(FlashCell), findsNothing);
  });

  testWidgets('BuySellTicketPage shows -- for unavailable symbol price', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final cubit = PortfolioCubit(
      repository: PortfolioRepositoryImpl(
        localStore: LocalStore(prefs: await SharedPreferences.getInstance()),
      ),
    );
    await cubit.loadPortfolio();
    final feed = PriceFeed();
    addTearDown(feed.dispose);
    await tester.pumpWidget(
      host(feed, const BuySellTicketPage(symbol: 'DELISTED'), cubit: cubit),
    );
    expect(find.text('--'), findsWidgets);
    expect(find.text('Live price unavailable for this stock'), findsOneWidget);
  });

  testWidgets('BuySellTicketPage does not rebuild TextField on price ticks', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final cubit = PortfolioCubit(
      repository: PortfolioRepositoryImpl(
        localStore: LocalStore(prefs: await SharedPreferences.getInstance()),
      ),
    );
    await cubit.loadPortfolio();
    final feed = PriceFeed();
    addTearDown(feed.dispose);
    await tester.pumpWidget(
      host(feed, const BuySellTicketPage(symbol: 'TCS'), cubit: cubit),
    );
    final fieldBefore = tester.widget<TextField>(find.byType(TextField));
    feed.updateQuote(
      feed.latest('TCS').copyWith(ltpPaise: 420000, seq: 5, dir: 1),
    );
    await tester.pump();
    final fieldAfter = tester.widget<TextField>(find.byType(TextField));
    expect(identical(fieldBefore, fieldAfter), isTrue);
  });

  testWidgets(
    'BuySellTicketPage shows no red border for valid qty when reconnecting',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final cubit = PortfolioCubit(
        repository: PortfolioRepositoryImpl(
          localStore: LocalStore(prefs: await SharedPreferences.getInstance()),
        ),
      );
      await cubit.loadPortfolio();
      final feed = PriceFeed();
      addTearDown(feed.dispose);
      feed.simulateDisconnect();
      addTearDown(() => tester.pump(const Duration(seconds: 6)));
      await tester.pumpWidget(
        host(feed, const BuySellTicketPage(symbol: 'TCS'), cubit: cubit),
      );
      await tester.pump();
      expect(
        find.text(
          'Waiting for live prices. Orders are paused while reconnecting.',
        ),
        findsWidgets,
      );
      final inputDecorator = tester.widget<InputDecorator>(
        find.byType(InputDecorator),
      );
      final border = inputDecorator.decoration.enabledBorder;
      final sideColor = border is OutlineInputBorder
          ? border.borderSide.color
          : null;
      expect(sideColor, isNot(AppColors.loss));
    },
  );
}
