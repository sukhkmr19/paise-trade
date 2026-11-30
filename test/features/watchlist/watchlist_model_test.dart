import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/features/watchlist/domain/watchlist.dart';
import 'package:trading_app/features/watchlist/data/watchlist_json.dart';

void main() {
  group('Watchlist Tests', () {
    test('toJson and fromJson work correctly', () {
      const model = Watchlist(
        id: 'w_1',
        name: 'Tech Stocks',
        symbols: ['TCS', 'INFY'],
      );

      final json = model.toJson();
      expect(json['id'], equals('w_1'));
      expect(json['name'], equals('Tech Stocks'));
      expect(json['symbols'], equals(['TCS', 'INFY']));

      final restored = WatchlistJson.fromJson(json);
      expect(restored, equals(model));
    });

    test('copyWith updates fields correctly', () {
      const model = Watchlist(
        id: 'w_1',
        name: 'Tech Stocks',
        symbols: ['TCS'],
      );

      final updated = model.copyWith(name: 'New Name', symbols: ['TCS', 'INFY']);
      expect(updated.id, equals('w_1'));
      expect(updated.name, equals('New Name'));
      expect(updated.symbols, equals(['TCS', 'INFY']));
    });
  });
}
