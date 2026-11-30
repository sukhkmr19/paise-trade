import 'package:equatable/equatable.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';

enum WatchlistStatus { initial, loading, loaded, error }

class WatchlistState extends Equatable {
  final WatchlistStatus status;
  final List<Watchlist> watchlists;
  final String? activeWatchlistId;

  /// Last failure (typed); UI maps it to localized text.
  final Object? errorMessage;
  final WatchlistNameError? nameError;

  const WatchlistState({
    this.status = WatchlistStatus.initial,
    this.watchlists = const [],
    this.activeWatchlistId,
    this.errorMessage,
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
    Object? errorMessage,
    WatchlistNameError? nameError,
    bool clearErrorMessage = false,
    bool clearNameError = false,
  }) {
    return WatchlistState(
      status: status ?? this.status,
      watchlists: watchlists ?? this.watchlists,
      activeWatchlistId: activeWatchlistId ?? this.activeWatchlistId,
      errorMessage: clearErrorMessage
          ? null
          : (errorMessage ?? this.errorMessage),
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
