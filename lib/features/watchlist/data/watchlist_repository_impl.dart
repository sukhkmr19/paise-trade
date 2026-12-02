import 'package:paise_trade/core/async/serial_executor.dart';
import 'package:paise_trade/core/storage/local_store.dart';
import 'package:paise_trade/core/storage/persistence_exception.dart';
import 'package:paise_trade/features/watchlist/domain/watchlist.dart';
import 'package:paise_trade/features/watchlist/domain/watchlist_repository.dart';
import 'package:paise_trade/features/watchlist/data/watchlist_json.dart';

class WatchlistRepositoryImpl implements WatchlistRepository {
  final LocalStore localStore;
  List<Watchlist>? _cachedWatchlists;
  final _serial = SerialExecutor();
  int _idSeq = 0;

  WatchlistRepositoryImpl({required this.localStore});

  static List<Watchlist> get defaultWatchlists => [
    const Watchlist(
      id: 'w_main',
      name: 'Main Watchlist',
      symbols: ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK'],
    ),
    const Watchlist(
      id: 'w_banking',
      name: 'Banking',
      symbols: ['HDFCBANK', 'ICICIBANK', 'SBIN', 'AXISBANK'],
    ),
  ];

  @override
  Future<List<Watchlist>> getWatchlists() async {
    if (_cachedWatchlists != null) {
      return List.unmodifiable(_cachedWatchlists!);
    }

    final data = await localStore.loadWatchlists(fallback: {});
    List<Watchlist> loaded = [];

    if (data.containsKey('watchlists') && data['watchlists'] is List) {
      final list = data['watchlists'] as List<dynamic>;
      for (final item in list) {
        try {
          if (item is Map) {
            loaded.add(WatchlistJson.fromJson(Map<String, dynamic>.from(item)));
          }
        } catch (e, st) {
          // Skip a corrupt entry instead of losing every watchlist; report it.
          localStore.reporter.report(
            e,
            st,
            context: 'Skipped corrupt watchlist',
          );
        }
      }
    } else if (data.isNotEmpty) {
      // Migrate legacy map structure: Map<String, List<String>>
      data.forEach((key, value) {
        if (value is List) {
          final symbols = value.map((e) => e.toString()).toList();
          loaded.add(
            Watchlist(
              id: 'w_${key.toLowerCase().replaceAll(RegExp(r'\s+'), '_')}',
              name: key,
              symbols: symbols,
            ),
          );
        }
      });
    }

    // Defaults only on first launch (nothing saved yet) or when every saved
    // entry was unreadable. An empty list the user saved stays empty.
    final savedList = data['watchlists'];
    final userEmptied = savedList is List && savedList.isEmpty;
    if (loaded.isEmpty && !userEmptied) {
      loaded = defaultWatchlists;
      await saveWatchlists(loaded);
    } else {
      _cachedWatchlists = List.from(loaded);
    }

    return List.unmodifiable(_cachedWatchlists!);
  }

  @override
  Future<void> saveWatchlists(List<Watchlist> watchlists) async {
    final payload = {'watchlists': watchlists.map((w) => w.toJson()).toList()};
    final ok = await localStore.saveWatchlists(payload);
    // Only update the cache once the write succeeded.
    if (!ok) throw const PersistenceException(LocalStore.watchlistsKey);
    _cachedWatchlists = List.from(watchlists);
  }

  Future<List<Watchlist>> _addWatchlist(String name) async {
    final current = List<Watchlist>.from(
      _cachedWatchlists ?? await getWatchlists(),
    );
    final newId = 'w_${DateTime.now().microsecondsSinceEpoch}_${_idSeq++}';
    final newWatchlist = Watchlist(
      id: newId,
      name: name.trim(),
      symbols: const [],
    );
    current.add(newWatchlist);
    await saveWatchlists(current);
    return current;
  }

  Future<List<Watchlist>> _renameWatchlist(String id, String newName) async {
    final current = List<Watchlist>.from(
      _cachedWatchlists ?? await getWatchlists(),
    );
    final index = current.indexWhere((w) => w.id == id);
    if (index != -1) {
      current[index] = current[index].copyWith(name: newName.trim());
      await saveWatchlists(current);
    }
    return current;
  }

  Future<List<Watchlist>> _deleteWatchlist(String id) async {
    final current = List<Watchlist>.from(
      _cachedWatchlists ?? await getWatchlists(),
    );
    // Deleting the last one leaves none; the page shows a "create a
    // watchlist" empty state instead of silently bringing defaults back.
    current.removeWhere((w) => w.id == id);
    await saveWatchlists(current);
    return current;
  }

  Future<List<Watchlist>> _addStock(String watchlistId, String symbol) async {
    final current = List<Watchlist>.from(
      _cachedWatchlists ?? await getWatchlists(),
    );
    final index = current.indexWhere((w) => w.id == watchlistId);
    if (index != -1) {
      final watchlist = current[index];
      if (!watchlist.symbols.contains(symbol)) {
        final updatedSymbols = List<String>.from(watchlist.symbols)
          ..add(symbol);
        current[index] = watchlist.copyWith(symbols: updatedSymbols);
        await saveWatchlists(current);
      }
    }
    return current;
  }

  Future<List<Watchlist>> _removeStock(
    String watchlistId,
    String symbol,
  ) async {
    final current = List<Watchlist>.from(
      _cachedWatchlists ?? await getWatchlists(),
    );
    final index = current.indexWhere((w) => w.id == watchlistId);
    if (index != -1) {
      final watchlist = current[index];
      final updatedSymbols = List<String>.from(watchlist.symbols)
        ..remove(symbol);
      current[index] = watchlist.copyWith(symbols: updatedSymbols);
      await saveWatchlists(current);
    }
    return current;
  }

  Future<List<Watchlist>> _reorderStocks(
    String watchlistId,
    int oldIndex,
    int newIndex,
  ) async {
    final current = List<Watchlist>.from(
      _cachedWatchlists ?? await getWatchlists(),
    );
    final index = current.indexWhere((w) => w.id == watchlistId);
    if (index == -1) return current;

    final watchlist = current[index];
    final symbols = List<String>.from(watchlist.symbols);
    if (oldIndex < 0 || oldIndex >= symbols.length) return current;

    // [newIndex] is the final position (ReorderableList.onReorderItem
    // already accounts for the removed item), so no further adjustment.
    final targetIndex = newIndex.clamp(0, symbols.length - 1);

    final symbol = symbols.removeAt(oldIndex);
    symbols.insert(targetIndex, symbol);

    current[index] = watchlist.copyWith(symbols: symbols);
    await saveWatchlists(current);
    return current;
  }

  // Every mutation is serialised: read-modify-write of the cached list and
  // the disk write can never interleave.
  @override
  Future<List<Watchlist>> addWatchlist(String name) =>
      _serial.run(() => _addWatchlist(name));

  @override
  Future<List<Watchlist>> renameWatchlist(String id, String newName) =>
      _serial.run(() => _renameWatchlist(id, newName));

  @override
  Future<List<Watchlist>> deleteWatchlist(String id) =>
      _serial.run(() => _deleteWatchlist(id));

  @override
  Future<List<Watchlist>> addStock(String watchlistId, String symbol) =>
      _serial.run(() => _addStock(watchlistId, symbol));

  @override
  Future<List<Watchlist>> removeStock(String watchlistId, String symbol) =>
      _serial.run(() => _removeStock(watchlistId, symbol));

  @override
  Future<List<Watchlist>> reorderStocks(
    String watchlistId,
    int oldIndex,
    int newIndex,
  ) => _serial.run(() => _reorderStocks(watchlistId, oldIndex, newIndex));
}
