import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository_impl.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_cubit.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_page.dart';

/// Drives the real ReorderableListView: dragging the first row below the
/// last one must put it last (guards against double index adjustment).
void main() {
  testWidgets('dragging a row to the bottom moves it to the last position', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final feed = MockPriceFeed();
    addTearDown(feed.dispose);
    final cubit = WatchlistCubit(
      repository: WatchlistRepositoryImpl(
        localStore: LocalStore(prefs: await SharedPreferences.getInstance()),
      ),
    );
    await cubit.loadWatchlists();
    final before = cubit.state.activeWatchlist!.symbols;

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: [
          RepositoryProvider<MarketFeed>.value(value: feed),
          RepositoryProvider<FeedSimulationControls>.value(value: feed),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BlocProvider.value(value: cubit, child: const WatchlistPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final handle = find.byIcon(Icons.drag_indicator).first;
    final gesture = await tester.startGesture(tester.getCenter(handle));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.moveBy(const Offset(0, 600));
    await tester.pump(const Duration(milliseconds: 100));
    await gesture.up();
    await tester.pumpAndSettle();

    final after = cubit.state.activeWatchlist!.symbols;
    expect(after.last, before.first);
    expect(after.first, before[1]);
  });
}
