import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paise_trade/app/app.dart';
import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:paise_trade/core/storage/local_store.dart';
import 'package:paise_trade/features/market/data/mock_price_feed.dart';
import 'package:paise_trade/features/market/domain/market_feed.dart';
import 'package:paise_trade/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:paise_trade/features/portfolio/domain/holding.dart';
import 'package:paise_trade/features/portfolio/domain/order.dart';
import 'package:paise_trade/features/portfolio/domain/portfolio_repository.dart';
import 'package:paise_trade/features/portfolio/domain/valuation.dart';
import 'package:paise_trade/features/portfolio/domain/wallet.dart';
import 'package:paise_trade/features/portfolio/presentation/holdings_page.dart';
import 'package:paise_trade/features/portfolio/presentation/portfolio_cubit.dart';
import 'package:paise_trade/features/watchlist/data/watchlist_repository_impl.dart';

class CountingStore extends LocalStore {
  int loads = 0;
  CountingStore(SharedPreferences p) : super(prefs: p);
  @override
  Future<Map<String, dynamic>> loadPortfolio({Map<String, dynamic>? fallback}) {
    loads++;
    return super.loadPortfolio(fallback: fallback);
  }
}

/// Repository whose reads fail until [healthy] is set.
class FlakyRepo implements PortfolioRepository {
  final PortfolioRepository inner;
  bool healthy = false;
  int snapshots = 0;
  FlakyRepo(this.inner);
  @override
  Future<PortfolioSnapshot> getSnapshot() async {
    snapshots++;
    if (!healthy) throw Exception('disk on fire: /data/secret/path');
    return inner.getSnapshot();
  }

  @override
  Future<Order> placeBuyOrder({
    required String symbol,
    required int quantity,
    required int pricePaise,
  }) => inner.placeBuyOrder(
    symbol: symbol,
    quantity: quantity,
    pricePaise: pricePaise,
  );
  @override
  Future<Order> placeSellOrder({
    required String symbol,
    required int quantity,
    required int pricePaise,
  }) => inner.placeSellOrder(
    symbol: symbol,
    quantity: quantity,
    pricePaise: pricePaise,
  );
  @override
  Future<Wallet> topUpWallet(int amountPaise) => inner.topUpWallet(amountPaise);
  @override
  Future<void> clearPortfolio() => inner.clearPortfolio();
}

/// Repository whose order placement waits for [gate].
class GatedRepo extends FlakyRepo {
  final gate = Completer<void>();
  GatedRepo(super.inner) {
    healthy = true;
  }
  @override
  Future<Order> placeBuyOrder({
    required String symbol,
    required int quantity,
    required int pricePaise,
  }) async {
    await gate.future;
    return super.placeBuyOrder(
      symbol: symbol,
      quantity: quantity,
      pricePaise: pricePaise,
    );
  }
}

void main() {
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('a trade costs 2 storage reads (was 6)', () async {
    final store = CountingStore(prefs);
    final cubit = PortfolioCubit(
      repository: PortfolioRepositoryImpl(localStore: store),
    );
    store.loads = 0;
    await cubit.executeOrder(
      symbol: 'TCS',
      side: OrderSide.buy,
      quantity: 1,
      pricePaise: 100,
    );
    expect(store.loads, 2); // 1 inside the order, 1 snapshot refresh
  });

  test(
    'a saved order is returned even if the refresh after it fails',
    () async {
      SharedPreferences.setMockInitialValues({});
      final inner = PortfolioRepositoryImpl(
        localStore: LocalStore(prefs: await SharedPreferences.getInstance()),
      );
      final cubit = PortfolioCubit(repository: FlakyRepo(inner));
      final order = await cubit.executeOrder(
        symbol: 'TCS',
        side: OrderSide.buy,
        quantity: 1,
        pricePaise: 10000,
      );
      expect(order.quantity, 1);
      expect((await inner.getSnapshot()).orders.single.id, order.id);
      expect(cubit.state.error, isNotNull);
      await cubit.close();
    },
  );

  test('concurrent executeOrder calls all apply', () async {
    final cubit = PortfolioCubit(
      repository: PortfolioRepositoryImpl(localStore: LocalStore(prefs: prefs)),
    );
    await Future.wait([
      for (var i = 0; i < 5; i++)
        cubit.executeOrder(
          symbol: 'ITC',
          side: OrderSide.buy,
          quantity: 2,
          pricePaise: 1000,
        ),
    ]);
    expect(cubit.state.holdings.single.quantity, 10);
    expect(cubit.state.orders.length, 5);
  });

  group('sorting', () {
    const a = Holding(symbol: 'A', quantity: 1, totalCostPaise: 100);
    const b = Holding(symbol: 'B', quantity: 1, totalCostPaise: 100);
    const c = Holding(symbol: 'C', quantity: 2, totalCostPaise: 100);
    final ltp = {
      'A': 150,
      'B': 90,
      'C': 50,
    }; // pnl: A+50 B-10 C 0 ; value A150 B90 C100
    List<String> order(SortOption o) =>
        sortHoldings(const [b, c, a], o, ltp).map((h) => h.symbol).toList();
    test('P&L desc / asc / value / name', () {
      expect(order(SortOption.pnlDesc), ['A', 'C', 'B']);
      expect(order(SortOption.pnlAsc), ['B', 'C', 'A']);
      expect(order(SortOption.valueDesc), ['A', 'C', 'B']);
      expect(order(SortOption.symbolAsc), ['A', 'B', 'C']);
    });
    test('ties break by symbol (stable between re-sorts)', () {
      final s = sortHoldings(
        const [b, a],
        SortOption.pnlDesc,
        {'A': 100, 'B': 100},
      );
      expect(s.map((h) => h.symbol), ['A', 'B']);
    });
  });

  test('changing sort keeps an existing error; clear is explicit', () {
    final s = const PortfolioState(error: 'x')
        .copyWith(sortOption: SortOption.valueDesc);
    expect(s.error, 'x');
    expect(s.copyWith(clearError: true).error, isNull);
  });

  testWidgets('holdings shows a recoverable error, never the raw exception', (
    tester,
  ) async {
    final repo = FlakyRepo(
      PortfolioRepositoryImpl(localStore: LocalStore(prefs: prefs)),
    );
    final cubit = PortfolioCubit(repository: repo);
    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<MarketFeed>.value(value: MockPriceFeed()),
        ],
        child: BlocProvider.value(
          value: cubit,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const HoldingsPage(),
          ),
        ),
      ),
    );
    await cubit.loadPortfolio();
    await tester.pump();
    expect(cubit.state.error, isA<Exception>());
    expect(find.text("Couldn't load your data"), findsOneWidget);
    expect(find.textContaining('disk on fire'), findsNothing);

    repo.healthy = true;
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump();
    expect(repo.snapshots, 2);
    expect(find.text('No Holdings Yet'), findsOneWidget);
  });

  testWidgets('dismissing the ticket while saving does not pop other routes', (
    tester,
  ) async {
    final feed = MockPriceFeed();
    final store = LocalStore(prefs: prefs);
    final repo = GatedRepo(PortfolioRepositoryImpl(localStore: store));
    await tester.pumpWidget(
      MyApp(
        marketFeed: feed,
        feedControls: feed,
        watchlistRepository: WatchlistRepositoryImpl(localStore: store),
        portfolioRepository: repo,
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('TCS').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONFIRM BUY ORDER'));
    await tester.pump();

    // User swipes the sheet away while the order is still saving.
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    repo.gate.complete();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Order placed: TCS'), findsOneWidget);
    expect(
      find.text('Markets').evaluate().isNotEmpty ||
          find.text('PaiseTrade').evaluate().isNotEmpty,
      isTrue,
      reason: 'home screen still there',
    );
    expect(((await repo.getSnapshot()).holdings).single.symbol, 'TCS');
  });

  testWidgets('price ticks update holdings without re-fetching them', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = LocalStore(prefs: prefs);
    final inner = PortfolioRepositoryImpl(localStore: store);
    await inner.placeBuyOrder(symbol: 'TCS', quantity: 2, pricePaise: 412050);
    await inner.placeBuyOrder(symbol: 'INFY', quantity: 3, pricePaise: 186520);
    final repo = FlakyRepo(inner)..healthy = true;
    final feed = MockPriceFeed();
    addTearDown(feed.dispose);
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
    await tester.pumpAndSettle();
    final readsBefore = repo.snapshots;
    final infyValue = tester.widget(find.text('₹5,595.60'));

    // TCS moves 412050 -> 413050: P&L becomes +₹20.00 on 2 shares.
    feed.updateQuote(
      feed.latest('TCS').copyWith(ltpPaise: 413050, seq: 1 << 20, dir: 1),
    );
    await tester.pump();

    expect(find.textContaining('20.00'), findsWidgets);
    expect(repo.snapshots, readsBefore, reason: 'no storage re-fetch');
    expect(
      identical(tester.widget(find.text('₹5,595.60')), infyValue),
      isTrue,
      reason: 'INFY row not rebuilt by a TCS tick',
    );
    await tester.pumpAndSettle();
  });

  testWidgets('share counts are pluralised', (tester) async {
    late AppLocalizations l10n;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (c) {
            l10n = c.l10n;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(l10n.sharesCount(1), '1 share');
    expect(l10n.sharesCount(12), '12 shares');
    expect(l10n.ordersCount(1), '1 order');
  });
}
