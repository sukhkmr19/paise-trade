import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:paise_trade/core/storage/local_store.dart';
import 'package:paise_trade/core/theme/app_theme.dart';
import 'package:paise_trade/features/market/data/mock_price_feed.dart';
import 'package:paise_trade/features/market/domain/market_feed.dart';
import 'package:paise_trade/features/market/presentation/flash_cell.dart';
import 'package:paise_trade/features/market/presentation/quote_tile.dart';
import 'package:paise_trade/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:paise_trade/features/portfolio/domain/order.dart';
import 'package:paise_trade/features/portfolio/presentation/portfolio_cubit.dart';
import 'package:paise_trade/features/trading/presentation/buy_sell_ticket_page.dart';
import 'package:paise_trade/features/trading/presentation/order_confirmation_page.dart';

Widget host(MockPriceFeed feed, Widget child, {PortfolioCubit? cubit}) {
  Widget app = MaterialApp(
    theme: AppTheme.light(),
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
    final feed = MockPriceFeed();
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

  testWidgets('a tick on one stock does not rebuild another row', (
    tester,
  ) async {
    final feed = MockPriceFeed();
    addTearDown(feed.dispose);
    await tester.pumpWidget(
      host(
        feed,
        const Column(
          children: [
            QuoteTile(symbol: 'RELIANCE'),
            QuoteTile(symbol: 'TCS'),
          ],
        ),
      ),
    );
    final relianceBefore = tester.widget(find.text('₹2,945.35'));

    feed.updateQuote(
      feed.latest('TCS').copyWith(ltpPaise: 413000, seq: 1, dir: 1),
    );
    await tester.pump();

    // TCS changed on screen...
    expect(find.text('₹4,130.00'), findsOneWidget);
    // ...while RELIANCE's price widget is the very same instance: not rebuilt.
    expect(
      identical(tester.widget(find.text('₹2,945.35')), relianceBefore),
      isTrue,
    );
    await tester.pumpAndSettle();
  });

  testWidgets('each quote row has one spoken label with price and direction', (
    tester,
  ) async {
    final feed = MockPriceFeed();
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
    final feed = MockPriceFeed();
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
    final feed = MockPriceFeed();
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
    final feed = MockPriceFeed();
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
    final feed = MockPriceFeed();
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
    final feed = MockPriceFeed();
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
    'BuySellTicketPage keeps EditableTextState mounted across errors',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final cubit = PortfolioCubit(
        repository: PortfolioRepositoryImpl(
          localStore: LocalStore(prefs: await SharedPreferences.getInstance()),
        ),
      );
      await cubit.loadPortfolio();
      final feed = MockPriceFeed();
      addTearDown(feed.dispose);
      await tester.pumpWidget(
        host(feed, const BuySellTicketPage(symbol: 'TCS'), cubit: cubit),
      );
      final editableBefore = tester.state<EditableTextState>(
        find.byType(EditableText),
      );

      await tester.enterText(find.byType(TextField), '9999999');
      await tester.pump();
      final editableError = tester.state<EditableTextState>(
        find.byType(EditableText),
      );
      expect(identical(editableBefore, editableError), isTrue);

      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      final editableEmpty = tester.state<EditableTextState>(
        find.byType(EditableText),
      );
      expect(identical(editableBefore, editableEmpty), isTrue);
    },
  );

  testWidgets('modal ticket pauses background row rebuilds until dismissed', (
    tester,
  ) async {
    final feed = MockPriceFeed();
    addTearDown(feed.dispose);
    var open = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: RepositoryProvider<MarketFeed>.value(
          value: feed,
          child: Builder(
            builder: (context) {
              final active = ModalRoute.isCurrentOf(context) ?? true;
              return Scaffold(
                body: TickerMode(
                  enabled: active,
                  child: Column(
                    children: [
                      const QuoteTile(symbol: 'TCS'),
                      ElevatedButton(
                        onPressed: () {
                          open = true;
                          showModalBottomSheet<void>(
                            context: context,
                            builder: (_) => const SizedBox(height: 120),
                          );
                        },
                        child: const Text('Open'),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );

    final rowElBefore = tester.element(find.text('₹4,120.50'));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(open, isTrue);

    // While covered by the modal sheet, background QuoteTile ignores ticks.
    feed.updateQuote(
      feed.latest('TCS').copyWith(ltpPaise: 425000, seq: 2, dir: 1),
    );
    await tester.pump();
    expect(
      identical(rowElBefore, tester.element(find.text('₹4,120.50'))),
      isTrue,
    );

    // Dismissing the modal re-enables TickerMode and reflects latest quote.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('₹4,250.00'), findsOneWidget);
  });
}
