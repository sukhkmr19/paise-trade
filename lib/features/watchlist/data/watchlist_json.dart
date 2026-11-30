import 'package:trading_app/features/watchlist/domain/watchlist.dart';

/// JSON mapping for [Watchlist]; kept in the data layer.
extension WatchlistJson on Watchlist {
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'symbols': symbols};

  static Watchlist fromJson(Map<String, dynamic> json) => Watchlist(
        id: (json['id'] as String?) ??
            (json['name'] as String? ??
                'w_${DateTime.now().millisecondsSinceEpoch}'),
        name: (json['name'] as String?) ?? 'Watchlist',
        symbols: (json['symbols'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
      );
}
