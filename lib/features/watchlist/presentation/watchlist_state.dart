import 'package:equatable/equatable.dart';
import 'package:trading_app/features/watchlist/models/watchlist_model.dart';

enum WatchlistStatus { initial, loading, loaded, error }

class WatchlistState extends Equatable {
  final WatchlistStatus status;
  final List<WatchlistModel> watchlists;
  final String? activeWatchlistId;
  final String? errorMessage;
  final String? nameError;

  const WatchlistState({
    this.status = WatchlistStatus.initial,
    this.watchlists = const [],
    this.activeWatchlistId,
    this.errorMessage,
    this.nameError,
  });

  WatchlistModel? get activeWatchlist {
    if (watchlists.isEmpty) return null;
    if (activeWatchlistId != null) {
      for (final w in watchlists) {
        if (w.id == activeWatchlistId) return w;
      }
    }
    return watchlists.first;
  }

  WatchlistState copyWith({
    WatchlistStatus? status,
    List<WatchlistModel>? watchlists,
    String? activeWatchlistId,
    String? errorMessage,
    String? nameError,
    bool clearErrorMessage = false,
    bool clearNameError = false,
  }) {
    return WatchlistState(
      status: status ?? this.status,
      watchlists: watchlists ?? this.watchlists,
      activeWatchlistId: activeWatchlistId ?? this.activeWatchlistId,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      nameError: clearNameError ? null : (nameError ?? this.nameError),
    );
  }

  @override
  List<Object?> get props => [
        status,
        watchlists,
        activeWatchlistId,
        errorMessage,
        nameError,
      ];
}
