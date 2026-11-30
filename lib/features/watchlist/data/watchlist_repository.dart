import 'package:trading_app/data/storage/local_store.dart';
import 'package:trading_app/features/watchlist/models/watchlist_model.dart';

abstract class WatchlistRepository {
  Future<List<WatchlistModel>> getWatchlists();
  Future<void> saveWatchlists(List<WatchlistModel> watchlists);
  Future<List<WatchlistModel>> addWatchlist(String name);
  Future<List<WatchlistModel>> renameWatchlist(String id, String newName);
  Future<List<WatchlistModel>> deleteWatchlist(String id);
  Future<List<WatchlistModel>> addStock(String watchlistId, String symbol);
  Future<List<WatchlistModel>> removeStock(String watchlistId, String symbol);
  Future<List<WatchlistModel>> reorderStocks(String watchlistId, int oldIndex, int newIndex);
}

class WatchlistRepositoryImpl implements WatchlistRepository {
  final LocalStore localStore;
  List<WatchlistModel>? _cachedWatchlists;

  WatchlistRepositoryImpl({required this.localStore});

  static List<WatchlistModel> get defaultWatchlists => [
        const WatchlistModel(
          id: 'w_main',
          name: 'Main Watchlist',
          symbols: ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK'],
        ),
        const WatchlistModel(
          id: 'w_banking',
          name: 'Banking',
          symbols: ['HDFCBANK', 'ICICIBANK', 'SBIN', 'AXISBANK'],
        ),
      ];

  @override
  Future<List<WatchlistModel>> getWatchlists() async {
    if (_cachedWatchlists != null) {
      return List.unmodifiable(_cachedWatchlists!);
    }

    final data = await localStore.loadWatchlists(fallback: {});
    List<WatchlistModel> loaded = [];

    if (data.containsKey('watchlists') && data['watchlists'] is List) {
      final list = data['watchlists'] as List<dynamic>;
      loaded = list
          .map((item) => WatchlistModel.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } else if (data.isNotEmpty) {
      // Migrate legacy map structure: Map<String, List<String>>
      data.forEach((key, value) {
        if (value is List) {
          final symbols = value.map((e) => e.toString()).toList();
          loaded.add(
            WatchlistModel(
              id: 'w_${key.toLowerCase().replaceAll(RegExp(r'\s+'), '_')}',
              name: key,
              symbols: symbols,
            ),
          );
        }
      });
    }

    if (loaded.isEmpty) {
      loaded = defaultWatchlists;
      await saveWatchlists(loaded);
    } else {
      _cachedWatchlists = List.from(loaded);
    }

    return List.unmodifiable(_cachedWatchlists!);
  }

  @override
  Future<void> saveWatchlists(List<WatchlistModel> watchlists) async {
    _cachedWatchlists = List.from(watchlists);
    final payload = {
      'watchlists': watchlists.map((w) => w.toJson()).toList(),
    };
    await localStore.saveWatchLists(payload);
  }

  @override
  Future<List<WatchlistModel>> addWatchlist(String name) async {
    final current = List<WatchlistModel>.from(_cachedWatchlists ?? await getWatchlists());
    final newId = 'w_${DateTime.now().millisecondsSinceEpoch}';
    final newWatchlist = WatchlistModel(
      id: newId,
      name: name.trim(),
      symbols: const [],
    );
    current.add(newWatchlist);
    await saveWatchlists(current);
    return current;
  }

  @override
  Future<List<WatchlistModel>> renameWatchlist(String id, String newName) async {
    final current = List<WatchlistModel>.from(_cachedWatchlists ?? await getWatchlists());
    final index = current.indexWhere((w) => w.id == id);
    if (index != -1) {
      current[index] = current[index].copyWith(name: newName.trim());
      await saveWatchlists(current);
    }
    return current;
  }

  @override
  Future<List<WatchlistModel>> deleteWatchlist(String id) async {
    final current = List<WatchlistModel>.from(_cachedWatchlists ?? await getWatchlists());
    current.removeWhere((w) => w.id == id);
    if (current.isEmpty) {
      current.addAll(defaultWatchlists);
    }
    await saveWatchlists(current);
    return current;
  }

  @override
  Future<List<WatchlistModel>> addStock(String watchlistId, String symbol) async {
    final current = List<WatchlistModel>.from(_cachedWatchlists ?? await getWatchlists());
    final index = current.indexWhere((w) => w.id == watchlistId);
    if (index != -1) {
      final watchlist = current[index];
      if (!watchlist.symbols.contains(symbol)) {
        final updatedSymbols = List<String>.from(watchlist.symbols)..add(symbol);
        current[index] = watchlist.copyWith(symbols: updatedSymbols);
        await saveWatchlists(current);
      }
    }
    return current;
  }

  @override
  Future<List<WatchlistModel>> removeStock(String watchlistId, String symbol) async {
    final current = List<WatchlistModel>.from(_cachedWatchlists ?? await getWatchlists());
    final index = current.indexWhere((w) => w.id == watchlistId);
    if (index != -1) {
      final watchlist = current[index];
      final updatedSymbols = List<String>.from(watchlist.symbols)..remove(symbol);
      current[index] = watchlist.copyWith(symbols: updatedSymbols);
      await saveWatchlists(current);
    }
    return current;
  }

  @override
  Future<List<WatchlistModel>> reorderStocks(
      String watchlistId, int oldIndex, int newIndex) async {
    final current = List<WatchlistModel>.from(_cachedWatchlists ?? await getWatchlists());
    final index = current.indexWhere((w) => w.id == watchlistId);
    if (index == -1) return current;

    final watchlist = current[index];
    final symbols = List<String>.from(watchlist.symbols);
    if (oldIndex < 0 || oldIndex >= symbols.length) return current;

    var targetIndex = newIndex;
    if (oldIndex < targetIndex) {
      targetIndex -= 1;
    }
    if (targetIndex < 0 || targetIndex >= symbols.length) {
      targetIndex = targetIndex.clamp(0, symbols.length - 1);
    }

    final symbol = symbols.removeAt(oldIndex);
    symbols.insert(targetIndex, symbol);

    current[index] = watchlist.copyWith(symbols: symbols);
    await saveWatchlists(current);
    return current;
  }
}
