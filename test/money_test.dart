import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money.dart';

void main() {
  group('PaiseMoney Tests', () {
    test('Conversions from rupees to paise and back', () {
      final m1 = PaiseMoney.fromRupees(2945.35);
      expect(m1.paise, equals(294535));
      expect(m1.rupees, equals(2945.35));

      final m2 = PaiseMoney.fromPaise(100000000);
      expect(m2.rupees, equals(1000000.0));
    });

    test('Formatting as Indian Rupee currency matches exact INR grouping', () {
      expect(const PaiseMoney.fromPaise(0).format(), '₹0.00');
      expect(const PaiseMoney.fromPaise(5).format(), '₹0.05');
      expect(const PaiseMoney.fromPaise(99).format(), '₹0.99');
      expect(const PaiseMoney.fromPaise(10000).format(), '₹100.00');
      expect(const PaiseMoney.fromPaise(99999).format(), '₹999.99');
      expect(const PaiseMoney.fromPaise(100000).format(), '₹1,000.00');
      expect(const PaiseMoney.fromPaise(294535).format(), '₹2,945.35');
      expect(const PaiseMoney.fromPaise(10000000).format(), '₹1,00,000.00');
      expect(const PaiseMoney.fromPaise(100000000).format(), '₹10,00,000.00');
      expect(
        const PaiseMoney.fromPaise(12345678901).format(),
        '₹12,34,56,789.01',
      );
      expect(const PaiseMoney.fromPaise(-294535).format(), '-₹2,945.35');
    });

    test('Arithmetic operations', () {
      final a = PaiseMoney.fromRupees(100.0);
      final b = PaiseMoney.fromRupees(50.0);

      expect((a + b).rupees, equals(150.0));
      expect((a - b).rupees, equals(50.0));
      expect((a * 3).rupees, equals(300.0));
      expect((a ~/ 4).rupees, equals(25.0));
    });

    test('Comparison operators and equality', () {
      final a = PaiseMoney.fromPaise(1000);
      final b = PaiseMoney.fromPaise(2000);
      final c = PaiseMoney.fromPaise(1000);

      expect(a == c, isTrue);
      expect(a < b, isTrue);
      expect(b > a, isTrue);
      expect(a <= c, isTrue);
      expect(b >= a, isTrue);
      expect(a.compareTo(b), isNegative);
      expect(b.compareTo(a), isPositive);
      expect(a.compareTo(c), equals(0));
    });
  });
}
