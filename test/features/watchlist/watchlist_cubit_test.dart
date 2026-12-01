import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';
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

    tearDown(() async {
      await cubit.close();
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
      expect(cubit.state.nameError, equals(WatchlistNameError.empty));
    });

    test('createWatchlist validates duplicate name', () async {
      await cubit.loadWatchlists();
      final result = await cubit.createWatchlist('main watchlist');
      expect(result, isFalse);
      expect(cubit.state.nameError, equals(WatchlistNameError.duplicate));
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
      expect(cubit.state.nameError, equals(WatchlistNameError.empty));

      result = await cubit.renameWatchlist(firstId, 'Banking');
      expect(result, isFalse);
      expect(cubit.state.nameError, equals(WatchlistNameError.duplicate));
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
      expect(cubit.state.activeWatchlist!.symbols[2], equals(originalFirst));
    });

    test(
      'toggleStock adds a missing stock and removes a present one',
      () async {
        await cubit.loadWatchlists();
        final id = cubit.state.activeWatchlistId!;
        expect(cubit.state.activeWatchlist!.symbols, isNot(contains('ITC')));

        await cubit.toggleStock(id, 'ITC');
        expect(cubit.state.activeWatchlist!.symbols, contains('ITC'));

        await cubit.toggleStock(id, 'ITC');
        expect(cubit.state.activeWatchlist!.symbols, isNot(contains('ITC')));
      },
    );

    test('toggleStock is a no-op for an unknown watchlist', () async {
      await cubit.loadWatchlists();
      final before = cubit.state;
      await cubit.toggleStock('missing', 'ITC');
      expect(cubit.state, equals(before));
    });

    test('removeWithUndo returns a token and restoreStock puts the stock '
        'back at its original index', () async {
      await cubit.loadWatchlists();
      final id = cubit.state.activeWatchlistId!;
      final original = List<String>.from(cubit.state.activeWatchlist!.symbols);
      final symbol = original[1];

      final token = await cubit.removeWithUndo(id, symbol);
      expect(token, isNotNull);
      expect(token!.index, equals(1));
      expect(cubit.state.activeWatchlist!.symbols, isNot(contains(symbol)));

      await cubit.restoreStock(token);
      expect(cubit.state.activeWatchlist!.symbols, equals(original));
    });

    test('restoreStock handles the last position', () async {
      await cubit.loadWatchlists();
      final id = cubit.state.activeWatchlistId!;
      final original = List<String>.from(cubit.state.activeWatchlist!.symbols);

      final token = await cubit.removeWithUndo(id, original.last);
      await cubit.restoreStock(token!);
      expect(cubit.state.activeWatchlist!.symbols, equals(original));
    });

    test(
      'removeWithUndo returns null when the stock is not in the list',
      () async {
        await cubit.loadWatchlists();
        final id = cubit.state.activeWatchlistId!;
        expect(await cubit.removeWithUndo(id, 'NOT_THERE'), isNull);
      },
    );

    test('restoreStock is a no-op once the watchlist is deleted', () async {
      await cubit.loadWatchlists();
      final id = cubit.state.activeWatchlistId!;
      final symbol = cubit.state.activeWatchlist!.symbols.first;

      final token = await cubit.removeWithUndo(id, symbol);
      await cubit.deleteWatchlist(id);
      await cubit.restoreStock(token!);
      expect(cubit.state.watchlists.any((w) => w.id == id), isFalse);
    });
  });
}
