import 'package:equatable/equatable.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';

enum WatchlistStatus { initial, loading, loaded, error }

class WatchlistState extends Equatable {
  final WatchlistStatus status;
  final List<Watchlist> watchlists;
  final String? activeWatchlistId;

  /// Last failure (typed); UI maps it to localized text.
  final Object? error;
  final WatchlistNameError? nameError;

  const WatchlistState({
    this.status = WatchlistStatus.initial,
    this.watchlists = const [],
    this.activeWatchlistId,
    this.error,
    this.nameError,
  });

  Watchlist? get activeWatchlist {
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
    List<Watchlist>? watchlists,
    String? activeWatchlistId,
    Object? error,
    WatchlistNameError? nameError,
    bool clearErrorMessage = false,
    bool clearNameError = false,
  }) {
    return WatchlistState(
      status: status ?? this.status,
      watchlists: watchlists ?? this.watchlists,
      activeWatchlistId: activeWatchlistId ?? this.activeWatchlistId,
      error: clearErrorMessage ? null : (error ?? this.error),
      nameError: clearNameError ? null : (nameError ?? this.nameError),
    );
  }

  @override
  List<Object?> get props => [
    status,
    watchlists,
    activeWatchlistId,
    error,
    nameError,
  ];
}
