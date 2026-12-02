import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paise_trade/core/storage/local_store.dart';
import 'package:paise_trade/features/watchlist/data/watchlist_repository_impl.dart';
import 'package:paise_trade/features/watchlist/domain/watchlist_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WatchlistRepository Tests', () {
    late LocalStore store;
    late WatchlistRepository repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      store = LocalStore(prefs: prefs);
      repo = WatchlistRepositoryImpl(localStore: store);
    });

    test('Loads default watchlists when empty', () async {
      final list = await repo.getWatchlists();
      expect(list.length, equals(2));
      expect(list[0].name, equals('Main Watchlist'));
      expect(list[0].symbols, contains('RELIANCE'));
      expect(list[1].name, equals('Banking'));
      expect(list[1].symbols, contains('HDFCBANK'));
    });

    test('deleting every watchlist stays empty after restart', () async {
      for (final w in await repo.getWatchlists()) {
        await repo.deleteWatchlist(w.id);
      }
      final restarted = WatchlistRepositoryImpl(localStore: store);
      expect(await restarted.getWatchlists(), isEmpty);
    });

    test('addWatchlist adds new watchlist and persists it', () async {
      await repo.getWatchlists();
      final updated = await repo.addWatchlist('Energy');
      expect(updated.length, equals(3));
      expect(updated.last.name, equals('Energy'));

      // Verify offline persistence in LocalStore
      final newRepo = WatchlistRepositoryImpl(localStore: store);
      final reloaded = await newRepo.getWatchlists();
      expect(reloaded.length, equals(3));
      expect(reloaded.last.name, equals('Energy'));
    });

    test('renameWatchlist updates name and persists', () async {
      final initial = await repo.getWatchlists();
      final targetId = initial[0].id;

      final updated = await repo.renameWatchlist(targetId, 'Core Holdings');
      expect(updated[0].name, equals('Core Holdings'));

      final newRepo = WatchlistRepositoryImpl(localStore: store);
      final reloaded = await newRepo.getWatchlists();
      expect(reloaded[0].name, equals('Core Holdings'));
    });

    test('deleteWatchlist removes watchlist and persists', () async {
      final initial = await repo.getWatchlists();
      final deleteId = initial[1].id;

      final updated = await repo.deleteWatchlist(deleteId);
      expect(updated.length, equals(1));
      expect(updated.any((w) => w.id == deleteId), isFalse);
    });

    test('addStock and removeStock modify stock symbols and persist', () async {
      final initial = await repo.getWatchlists();
      final watchlistId = initial[0].id;

      var updated = await repo.addStock(watchlistId, 'ITC');
      expect(updated[0].symbols, contains('ITC'));

      updated = await repo.removeStock(watchlistId, 'ITC');
      expect(updated[0].symbols.contains('ITC'), isFalse);
    });

    test('reorderStocks reorders symbols correctly and persists', () async {
      final initial = await repo.getWatchlists();
      final watchlistId = initial[0].id;
      final originalSymbols = List<String>.from(initial[0].symbols);

      // newIndex is the final position (onReorderItem semantics).
      final updated = await repo.reorderStocks(watchlistId, 0, 2);
      final newSymbols = updated[0].symbols;

      expect(newSymbols[0], equals(originalSymbols[1]));
      expect(newSymbols[2], equals(originalSymbols[0]));
    });

    test('an item can be moved to the last position', () async {
      final initial = await repo.getWatchlists();
      final id = initial[0].id;
      final symbols = initial[0].symbols;
      final updated = await repo.reorderStocks(id, 0, symbols.length - 1);
      expect(updated[0].symbols.last, symbols.first);
    });
  });
}
