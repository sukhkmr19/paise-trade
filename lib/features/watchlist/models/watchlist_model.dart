import 'package:equatable/equatable.dart';

class WatchlistModel extends Equatable {
  final String id;
  final String name;
  final List<String> symbols;

  const WatchlistModel({
    required this.id,
    required this.name,
    required this.symbols,
  });

  WatchlistModel copyWith({
    String? id,
    String? name,
    List<String>? symbols,
  }) {
    return WatchlistModel(
      id: id ?? this.id,
      name: name ?? this.name,
      symbols: symbols ?? List.from(this.symbols),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'symbols': symbols,
    };
  }

  factory WatchlistModel.fromJson(Map<String, dynamic> json) {
    return WatchlistModel(
      id: (json['id'] as String?) ?? (json['name'] as String? ?? 'w_${DateTime.now().millisecondsSinceEpoch}'),
      name: (json['name'] as String?) ?? 'Watchlist',
      symbols: (json['symbols'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }

  @override
  List<Object?> get props => [id, name, symbols];
}
