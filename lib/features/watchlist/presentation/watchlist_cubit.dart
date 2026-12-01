import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';
import 'package:trading_app/features/watchlist/domain/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_state.dart';

/// What [WatchlistCubit.removeWithUndo] removed, so it can be put back.
class StockRestoreToken {
  final String watchlistId;
  final String symbol;
  final int index;

  const StockRestoreToken({
    required this.watchlistId,
    required this.symbol,
    required this.index,
  });
}

class WatchlistCubit extends Cubit<WatchlistState> {
  final WatchlistRepository repository;

  WatchlistCubit({required this.repository}) : super(const WatchlistState());

  Future<void> loadWatchlists() async {
    emit(state.copyWith(status: WatchlistStatus.loading));
    try {
      final watchlists = await repository.getWatchlists();
      final activeId =
          state.activeWatchlistId != null &&
              watchlists.any((w) => w.id == state.activeWatchlistId)
          ? state.activeWatchlistId
          : (watchlists.isNotEmpty ? watchlists.first.id : null);

      emit(
        state.copyWith(
          status: WatchlistStatus.loaded,
          watchlists: watchlists,
          activeWatchlistId: activeId,
        ),
      );
    } catch (e) {
      emit(state.copyWith(status: WatchlistStatus.error, errorMessage: e));
    }
  }

  void selectWatchlist(String id) {
    if (state.watchlists.any((w) => w.id == id)) {
      emit(
        state.copyWith(
          activeWatchlistId: id,
          clearNameError: true,
          clearErrorMessage: true,
        ),
      );
    }
  }

  void clearNameError() {
    if (state.nameError != null) {
      emit(state.copyWith(clearNameError: true));
    }
  }

  Future<bool> createWatchlist(String name) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      emit(state.copyWith(nameError: WatchlistNameError.empty));
      return false;
    }

    final isDuplicate = state.watchlists.any(
      (w) => w.name.trim().toLowerCase() == trimmedName.toLowerCase(),
    );
    if (isDuplicate) {
      emit(state.copyWith(nameError: WatchlistNameError.duplicate));
      return false;
    }

    try {
      final updatedList = await repository.addWatchlist(trimmedName);
      final newWatchlist = updatedList.firstWhere(
        (w) => w.name == trimmedName,
        orElse: () => updatedList.last,
      );

      emit(
        state.copyWith(
          watchlists: updatedList,
          activeWatchlistId: newWatchlist.id,
          clearNameError: true,
          clearErrorMessage: true,
        ),
      );
      return true;
    } catch (e) {
      emit(state.copyWith(errorMessage: e));
      return false;
    }
  }

  Future<bool> renameWatchlist(String id, String newName) async {
    final trimmedName = newName.trim();
    if (trimmedName.isEmpty) {
      emit(state.copyWith(nameError: WatchlistNameError.empty));
      return false;
    }

    final isDuplicate = state.watchlists.any(
      (w) =>
          w.id != id &&
          w.name.trim().toLowerCase() == trimmedName.toLowerCase(),
    );
    if (isDuplicate) {
      emit(state.copyWith(nameError: WatchlistNameError.duplicate));
      return false;
    }

    try {
      final updatedList = await repository.renameWatchlist(id, trimmedName);
      emit(
        state.copyWith(
          watchlists: updatedList,
          clearNameError: true,
          clearErrorMessage: true,
        ),
      );
      return true;
    } catch (e) {
      emit(state.copyWith(errorMessage: e));
      return false;
    }
  }

  Future<void> deleteWatchlist(String id) async {
    try {
      final updatedList = await repository.deleteWatchlist(id);
      String? newActiveId = state.activeWatchlistId;

      if (newActiveId == id || !updatedList.any((w) => w.id == newActiveId)) {
        newActiveId = updatedList.isNotEmpty ? updatedList.first.id : null;
      }

      emit(
        state.copyWith(
          watchlists: updatedList,
          activeWatchlistId: newActiveId,
          clearNameError: true,
          clearErrorMessage: true,
        ),
      );
    } catch (e) {
      emit(state.copyWith(errorMessage: e));
    }
  }

  Future<void> addStockToWatchlist(String watchlistId, String symbol) async {
    try {
      final updatedList = await repository.addStock(watchlistId, symbol);
      emit(state.copyWith(watchlists: updatedList, clearErrorMessage: true));
    } catch (e) {
      emit(state.copyWith(errorMessage: e));
    }
  }

  Future<void> removeStockFromWatchlist(
    String watchlistId,
    String symbol,
  ) async {
    try {
      final updatedList = await repository.removeStock(watchlistId, symbol);
      emit(state.copyWith(watchlists: updatedList, clearErrorMessage: true));
    } catch (e) {
      emit(state.copyWith(errorMessage: e));
    }
  }

  Future<void> reorderStocks(
    String watchlistId,
    int oldIndex,
    int newIndex,
  ) async {
    try {
      final updatedList = await repository.reorderStocks(
        watchlistId,
        oldIndex,
        newIndex,
      );
      emit(state.copyWith(watchlists: updatedList, clearErrorMessage: true));
    } catch (e) {
      emit(state.copyWith(errorMessage: e));
    }
  }

  /// Adds [symbol] if absent, removes it if present.
  Future<void> toggleStock(String watchlistId, String symbol) async {
    final list = _find(watchlistId);
    if (list == null) return;
    if (list.symbols.contains(symbol)) {
      await removeStockFromWatchlist(watchlistId, symbol);
    } else {
      await addStockToWatchlist(watchlistId, symbol);
    }
  }

  /// Removes [symbol] and returns a token for [restoreStock], or null when
  /// nothing was removed.
  Future<StockRestoreToken?> removeWithUndo(
    String watchlistId,
    String symbol,
  ) async {
    final index = _find(watchlistId)?.symbols.indexOf(symbol) ?? -1;
    if (index < 0) return null;
    await removeStockFromWatchlist(watchlistId, symbol);
    if (_find(watchlistId)?.symbols.contains(symbol) ?? true) return null;
    return StockRestoreToken(
      watchlistId: watchlistId,
      symbol: symbol,
      index: index,
    );
  }

  /// Puts a removed stock back at its original position. No-op if the
  /// watchlist was deleted meanwhile.
  Future<void> restoreStock(StockRestoreToken token) async {
    if (_find(token.watchlistId) == null) return;
    await addStockToWatchlist(token.watchlistId, token.symbol);
    final updated = _find(token.watchlistId);
    if (updated == null) return;
    final currentIdx = updated.symbols.indexOf(token.symbol);
    if (currentIdx < 0) return;
    final target = token.index.clamp(0, updated.symbols.length - 1);
    if (target == currentIdx) return;
    await reorderStocks(token.watchlistId, currentIdx, target);
  }

  Watchlist? _find(String id) =>
      state.watchlists.where((w) => w.id == id).firstOrNull;
}
