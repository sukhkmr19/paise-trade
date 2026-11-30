import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository_impl.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_cubit.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_state.dart';
import 'package:trading_app/features/watchlist/domain/watchlist_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WatchlistCubit Tests', () {
    late LocalStore store;
    late WatchlistRepository repo;
    late WatchlistCubit cubit;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      store = LocalStore(prefs: prefs);
      repo = WatchlistRepositoryImpl(localStore: store);
      cubit = WatchlistCubit(repository: repo);
    });

    tearDown(() {
      cubit.close();
    });

    test(
      'loadWatchlists emits loaded status and sets default active Watchlist',
      () async {
        await cubit.loadWatchlists();
        expect(cubit.state.status, equals(WatchlistStatus.loaded));
        expect(cubit.state.watchlists.length, equals(2));
        expect(
          cubit.state.activeWatchlistId,
          equals(cubit.state.watchlists.first.id),
        );
        expect(
          cubit.state.activeWatchlist,
          equals(cubit.state.watchlists.first),
        );
      },
    );

    test('selectWatchlist changes activeWatchlistId', () async {
      await cubit.loadWatchlists();
      final secondId = cubit.state.watchlists[1].id;

      cubit.selectWatchlist(secondId);
      expect(cubit.state.activeWatchlistId, equals(secondId));
      expect(cubit.state.activeWatchlist!.id, equals(secondId));
    });

    test('createWatchlist validates empty name', () async {
      await cubit.loadWatchlists();
      final result = await cubit.createWatchlist('   ');
      expect(result, isFalse);
      expect(cubit.state.nameError, equals('Watchlist name cannot be empty'));
    });

    test('createWatchlist validates duplicate name', () async {
      await cubit.loadWatchlists();
      final result = await cubit.createWatchlist('main watchlist');
      expect(result, isFalse);
      expect(
        cubit.state.nameError,
        equals('Watchlist with this name already exists'),
      );
    });

    test('createWatchlist creates new list when valid', () async {
      await cubit.loadWatchlists();
      final result = await cubit.createWatchlist('F&O Watchlist');
      expect(result, isTrue);
      expect(cubit.state.nameError, isNull);
      expect(cubit.state.watchlists.length, equals(3));
      expect(cubit.state.activeWatchlist!.name, equals('F&O Watchlist'));
    });

    test('renameWatchlist validates duplicate and empty names', () async {
      await cubit.loadWatchlists();
      final firstId = cubit.state.watchlists[0].id;

      var result = await cubit.renameWatchlist(firstId, '');
      expect(result, isFalse);
      expect(cubit.state.nameError, equals('Watchlist name cannot be empty'));

      result = await cubit.renameWatchlist(firstId, 'Banking');
      expect(result, isFalse);
      expect(
        cubit.state.nameError,
        equals('Watchlist with this name already exists'),
      );
    });

    test(
      'addStockToWatchlist and removeStockFromWatchlist work correctly',
      () async {
        await cubit.loadWatchlists();
        final activeId = cubit.state.activeWatchlistId!;

        await cubit.addStockToWatchlist(activeId, 'ITC');
        expect(cubit.state.activeWatchlist!.symbols, contains('ITC'));

        await cubit.removeStockFromWatchlist(activeId, 'ITC');
        expect(cubit.state.activeWatchlist!.symbols.contains('ITC'), isFalse);
      },
    );

    test('reorderStocks updates stock order in active watchlist', () async {
      await cubit.loadWatchlists();
      final activeId = cubit.state.activeWatchlistId!;
      final originalFirst = cubit.state.activeWatchlist!.symbols[0];

      await cubit.reorderStocks(activeId, 0, 2);
      expect(cubit.state.activeWatchlist!.symbols[1], equals(originalFirst));
    });
  });
}
