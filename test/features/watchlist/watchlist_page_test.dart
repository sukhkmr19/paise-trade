import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:paise_trade/features/market/data/mock_price_feed.dart';
import 'package:paise_trade/core/storage/local_store.dart';
import 'package:paise_trade/features/watchlist/data/watchlist_repository_impl.dart';
import 'package:paise_trade/features/watchlist/presentation/watchlist_cubit.dart';
import 'package:paise_trade/features/watchlist/presentation/watchlist_page.dart';
import 'package:paise_trade/features/watchlist/domain/watchlist_repository.dart';
import 'package:paise_trade/features/market/domain/market_feed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalStore store;
  late WatchlistRepository repo;
  late WatchlistCubit cubit;

  late MockPriceFeed feed;
  tearDown(() => feed.dispose());

  setUp(() async {
    feed = MockPriceFeed();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    store = LocalStore(prefs: prefs);
    repo = WatchlistRepositoryImpl(localStore: store);
    cubit = WatchlistCubit(repository: repo);
  });

  tearDown(() async {
    await cubit.close();
  });

  Widget buildTestApp({void Function(String symbol)? onTapStock}) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<MarketFeed>.value(value: feed),
        RepositoryProvider<FeedSimulationControls>.value(value: feed),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: BlocProvider.value(
          value: cubit,
          child: WatchlistPage(onTapStock: onTapStock),
        ),
      ),
    );
  }

  testWidgets('Renders watchlists tabs and stock tiles', (tester) async {
    await cubit.loadWatchlists();
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    expect(find.text('Watchlists'), findsOneWidget);
    expect(find.text('Main Watchlist'), findsOneWidget);
    expect(find.text('Banking'), findsOneWidget);
    expect(find.text('RELIANCE'), findsOneWidget);
    expect(find.text('TCS'), findsOneWidget);
  });

  testWidgets('Switching tabs changes active watchlist', (tester) async {
    await cubit.loadWatchlists();
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    // Tap 'Banking' chip
    await tester.tap(find.text('Banking'));
    await tester.pumpAndSettle();

    expect(cubit.state.activeWatchlist!.name, equals('Banking'));
    expect(find.text('ICICIBANK'), findsOneWidget);
    expect(find.text('SBIN'), findsOneWidget);
  });

  testWidgets('Tapping stock tile calls onTap callback', (tester) async {
    String? tappedSymbol;
    await cubit.loadWatchlists();
    await tester.pumpWidget(
      buildTestApp(
        onTapStock: (sym) {
          tappedSymbol = sym;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('RELIANCE'));
    await tester.pumpAndSettle();

    expect(tappedSymbol, equals('RELIANCE'));
  });

  testWidgets('Creating watchlist dialog validates and creates watchlist', (
    tester,
  ) async {
    await cubit.loadWatchlists();
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    // Tap New List chip
    await tester.tap(find.byKey(const ValueKey('create_watchlist_chip')));
    await tester.pumpAndSettle();

    expect(find.text('Create Watchlist'), findsOneWidget);

    // Try submitting empty name
    await tester.tap(find.byKey(const ValueKey('submit_create_watchlist')));
    await tester.pumpAndSettle();

    expect(find.text('Watchlist name cannot be empty'), findsOneWidget);

    // Enter valid name
    await tester.enterText(
      find.byKey(const ValueKey('create_watchlist_input')),
      'My Sector',
    );
    await tester.tap(find.byKey(const ValueKey('submit_create_watchlist')));
    await tester.pumpAndSettle();

    expect(find.text('My Sector'), findsOneWidget);
    expect(cubit.state.activeWatchlist!.name, equals('My Sector'));
  });

  testWidgets('Stock picker modal opens and allows adding stock', (
    tester,
  ) async {
    await cubit.loadWatchlists();
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    // Tap Add Stock FAB
    await tester.tap(find.byKey(const ValueKey('add_stocks_fab')));
    await tester.pumpAndSettle();

    expect(find.text('Add Stocks'), findsWidgets);
    expect(find.byType(TextField), findsOneWidget);

    // Filter stocks
    await tester.enterText(find.byType(TextField), 'ITC');
    await tester.pumpAndSettle();

    final pickerTile = find.byKey(const ValueKey('picker_ITC'));
    expect(pickerTile, findsOneWidget);

    // Tap ITC picker tile to add
    await tester.tap(pickerTile);
    await tester.pumpAndSettle();

    expect(cubit.state.activeWatchlist!.symbols, contains('ITC'));
  });

  testWidgets('duplicate name keeps the dialog open with an inline error', (
    tester,
  ) async {
    await cubit.loadWatchlists();
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('create_watchlist_chip')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('create_watchlist_input')),
      'banking',
    );
    await tester.tap(find.byKey(const ValueKey('submit_create_watchlist')));
    await tester.pumpAndSettle();

    expect(
      find.text('Watchlist with this name already exists'),
      findsOneWidget,
    );
    expect(find.text('Create Watchlist'), findsOneWidget); // still open
    expect(cubit.state.watchlists.length, 2);
  });

  testWidgets('picker shows live state and tapping an added stock removes it', (
    tester,
  ) async {
    await cubit.loadWatchlists();
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('add_stocks_fab')));
    await tester.pumpAndSettle();

    // RELIANCE is in Main Watchlist -> shown as added.
    final rel = find.byKey(const ValueKey('picker_RELIANCE'));
    expect(
      find.descendant(of: rel, matching: find.byIcon(Icons.check_circle)),
      findsOneWidget,
    );
    await tester.tap(rel);
    await tester.pumpAndSettle();
    expect(cubit.state.activeWatchlist!.symbols, isNot(contains('RELIANCE')));
    expect(
      find.descendant(of: rel, matching: find.byIcon(Icons.add_circle_outline)),
      findsOneWidget,
    );
  });

  testWidgets('the removed-stock undo bar goes away on its own', (
    tester,
  ) async {
    await cubit.loadWatchlists();
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    await tester.drag(find.text('RELIANCE'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('Undo after the watchlist was deleted does not crash', (
    tester,
  ) async {
    await cubit.loadWatchlists();
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();
    final id = cubit.state.activeWatchlistId!;
    await tester.drag(find.text('RELIANCE'), const Offset(-500, 0));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);
    await cubit.deleteWatchlist(id);
    await tester.pump();
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Tapping active watchlist overflow menu opens Rename and Delete actions',
    (tester) async {
      await cubit.loadWatchlists();
      await tester.pumpWidget(buildTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();

      expect(find.text('Rename Watchlist'), findsOneWidget);
      expect(find.text('Delete Watchlist'), findsOneWidget);

      await tester.tap(find.text('Rename Watchlist'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Core Picks');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Core Picks'), findsOneWidget);
      expect(cubit.state.activeWatchlist!.name, equals('Core Picks'));

      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete Watchlist'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(cubit.state.watchlists.length, equals(1));
      expect(find.text('Banking'), findsOneWidget);
    },
  );

  testWidgets('Picker shows added count, clear search, and Done closes sheet', (
    tester,
  ) async {
    await cubit.loadWatchlists();
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('add_stocks_fab')));
    await tester.pumpAndSettle();

    expect(find.text('4 of 10 added'), findsOneWidget);
    expect(find.text('Main Watchlist · 4 of 10 added'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'ITC');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('clear_picker_search')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('clear_picker_search')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('picker_RELIANCE')), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('picker_ITC')),
      120,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .last,
    );
    await tester.tap(find.byKey(const ValueKey('picker_ITC')));
    await tester.pumpAndSettle();
    expect(find.text('5 of 10 added'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('picker_done_btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('picker_done_btn')), findsNothing);
  });

  testWidgets('Create dialog quick suggestion pill fills and creates list', (
    tester,
  ) async {
    await cubit.loadWatchlists();
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('create_watchlist_chip')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('IT Picks'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('submit_create_watchlist')));
    await tester.pumpAndSettle();

    expect(find.text('IT Picks'), findsOneWidget);
    expect(cubit.state.activeWatchlist!.name, equals('IT Picks'));
  });
}
