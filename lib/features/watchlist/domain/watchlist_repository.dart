import 'package:trading_app/features/watchlist/domain/watchlist.dart';

/// Domain contract for watchlist persistence. Implemented in the data layer.
abstract class WatchlistRepository {
  Future<List<Watchlist>> getWatchlists();
  Future<void> saveWatchlists(List<Watchlist> watchlists);
  Future<List<Watchlist>> addWatchlist(String name);
  Future<List<Watchlist>> renameWatchlist(String id, String newName);
  Future<List<Watchlist>> deleteWatchlist(String id);
  Future<List<Watchlist>> addStock(String watchlistId, String symbol);
  Future<List<Watchlist>> removeStock(String watchlistId, String symbol);
  Future<List<Watchlist>> reorderStocks(
    String watchlistId,
    int oldIndex,
    int newIndex,
  );
}
