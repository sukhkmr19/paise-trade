import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/presentation/portfolio_cubit.dart';
import 'package:trading_app/features/profile/presentation/profile_page.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository_impl.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_cubit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Wallet Top-Up Repository', () {
    late LocalStore store;
    late PortfolioRepositoryImpl repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      store = LocalStore(prefs: await SharedPreferences.getInstance());
      repo = PortfolioRepositoryImpl(localStore: store);
    });

    test('topUpWallet adds exact paise and persists across reload', () async {
      final w = await repo.topUpWallet(5000000); // +₹50,000.00
      expect(w.balancePaise, AppConstants.startingWalletBalancePaise + 5000000);

      final reloaded = PortfolioRepositoryImpl(localStore: store);
      final snap = await reloaded.getSnapshot();
      expect(
        snap.wallet.balancePaise,
        AppConstants.startingWalletBalancePaise + 5000000,
      );
    });

    test('topUpWallet rejects non-positive and over-cap amounts', () async {
      await expectLater(() => repo.topUpWallet(0), throwsArgumentError);
      await expectLater(() => repo.topUpWallet(-100), throwsArgumentError);
      await expectLater(
        () => repo.topUpWallet(AppConstants.maxWalletBalancePaise),
        throwsArgumentError,
      );
      expect(
        (await repo.getSnapshot()).wallet.balancePaise,
        AppConstants.startingWalletBalancePaise,
      );
    });

    test('concurrent topUpWallet and buy order serialize cleanly', () async {
      await Future.wait([
        repo.topUpWallet(2500000), // +₹25,000.00
        repo.placeBuyOrder(symbol: 'TCS', quantity: 2, pricePaise: 412050),
      ]);
      final snap = await repo.getSnapshot();
      expect(
        snap.wallet.balancePaise,
        AppConstants.startingWalletBalancePaise + 2500000 - 2 * 412050,
      );
      expect(snap.holdings.single.quantity, 2);
    });
  });

  group('ProfilePage UI Flows', () {
    late MockPriceFeed feed;
    late PortfolioRepositoryImpl portfolioRepo;
    late WatchlistRepositoryImpl watchlistRepo;
    late PortfolioCubit portfolioCubit;
    late WatchlistCubit watchlistCubit;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final store = LocalStore(prefs: await SharedPreferences.getInstance());
      feed = MockPriceFeed(autoStart: true);
      portfolioRepo = PortfolioRepositoryImpl(localStore: store);
      watchlistRepo = WatchlistRepositoryImpl(localStore: store);
      portfolioCubit = PortfolioCubit(repository: portfolioRepo);
      watchlistCubit = WatchlistCubit(repository: watchlistRepo);
      await portfolioCubit.loadPortfolio();
      await watchlistCubit.loadWatchlists();
    });

    tearDown(() async {
      feed.dispose();
      await portfolioCubit.close();
      await watchlistCubit.close();
    });

    Widget buildHost() => MultiRepositoryProvider(
      providers: [
        RepositoryProvider<MarketFeed>.value(value: feed),
        RepositoryProvider<FeedSimulationControls>.value(value: feed),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<PortfolioCubit>.value(value: portfolioCubit),
          BlocProvider<WatchlistCubit>.value(value: watchlistCubit),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ProfilePage(),
        ),
      ),
    );

    testWidgets(
      'quick and custom top-up update balance; invalid input blocks',
      (tester) async {
        await tester.pumpWidget(buildHost());
        await tester.pumpAndSettle();

        expect(find.text('₹10,00,000.00'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('quick_topup_50000')));
        await tester.pumpAndSettle();
        expect(find.text('₹10,50,000.00'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('topup_submit_btn')));
        await tester.pump();
        expect(
          find.text('Enter a whole amount between ₹1 and ₹1,00,00,000'),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const ValueKey('custom_topup_input')),
          '25000',
        );
        await tester.tap(find.byKey(const ValueKey('topup_submit_btn')));
        await tester.pumpAndSettle();
        expect(find.text('₹10,75,000.00'), findsOneWidget);
      },
    );

    testWidgets('feed toggle pauses and resumes, reset restores defaults', (
      tester,
    ) async {
      await portfolioCubit.executeOrder(
        symbol: 'RELIANCE',
        side: OrderSide.buy,
        quantity: 2,
        pricePaise: 294535,
      );
      await tester.pumpWidget(buildHost());
      await tester.pumpAndSettle();

      final listScrollable = find.byType(Scrollable).first;
      expect(feed.isRunning, isTrue);
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('profile_feed_switch')),
        150,
        scrollable: listScrollable,
      );
      await tester.tap(find.byKey(const ValueKey('profile_feed_switch')));
      await tester.pumpAndSettle();
      expect(feed.isRunning, isFalse);

      await tester.tap(find.byKey(const ValueKey('profile_feed_switch')));
      await tester.pumpAndSettle();
      expect(feed.isRunning, isTrue);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('reset_portfolio_tile')),
        150,
        scrollable: listScrollable,
      );
      await tester.tap(find.byKey(const ValueKey('reset_portfolio_tile')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();

      expect(portfolioCubit.state.holdings, isEmpty);
      expect(portfolioCubit.state.orders, isEmpty);
      expect(
        portfolioCubit.state.wallet.balancePaise,
        AppConstants.startingWalletBalancePaise,
      );
      feed.pause();
    });

    testWidgets('ProfileAvatarButton in MyApp opens Profile & Wallet screen', (
      tester,
    ) async {
      await tester.pumpWidget(
        MyApp(
          marketFeed: feed,
          feedControls: feed,
          watchlistRepository: watchlistRepo,
          portfolioRepository: portfolioRepo,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('profile_avatar_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Profile & Wallet'), findsOneWidget);
      expect(find.text('Apex Trader'), findsOneWidget);
      expect(find.text('₹10,00,000.00'), findsOneWidget);
      feed.pause();
    });
  });
}
