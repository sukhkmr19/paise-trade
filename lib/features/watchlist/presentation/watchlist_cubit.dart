import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/features/watchlist/domain/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_state.dart';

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
      emit(
        state.copyWith(
          status: WatchlistStatus.error,
          errorMessage: e.toString(),
        ),
      );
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
      emit(state.copyWith(nameError: 'Watchlist name cannot be empty'));
      return false;
    }

    final isDuplicate = state.watchlists.any(
      (w) => w.name.trim().toLowerCase() == trimmedName.toLowerCase(),
    );
    if (isDuplicate) {
      emit(
        state.copyWith(nameError: 'Watchlist with this name already exists'),
      );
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
      emit(state.copyWith(errorMessage: e.toString()));
      return false;
    }
  }

  Future<bool> renameWatchlist(String id, String newName) async {
    final trimmedName = newName.trim();
    if (trimmedName.isEmpty) {
      emit(state.copyWith(nameError: 'Watchlist name cannot be empty'));
      return false;
    }

    final isDuplicate = state.watchlists.any(
      (w) =>
          w.id != id &&
          w.name.trim().toLowerCase() == trimmedName.toLowerCase(),
    );
    if (isDuplicate) {
      emit(
        state.copyWith(nameError: 'Watchlist with this name already exists'),
      );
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
      emit(state.copyWith(errorMessage: e.toString()));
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
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }

  Future<void> addStockToWatchlist(String watchlistId, String symbol) async {
    try {
      final updatedList = await repository.addStock(watchlistId, symbol);
      emit(state.copyWith(watchlists: updatedList, clearErrorMessage: true));
    } catch (e) {
      emit(state.copyWith(errorMessage: e.toString()));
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
      emit(state.copyWith(errorMessage: e.toString()));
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
      emit(state.copyWith(errorMessage: e.toString()));
    }
  }
}
