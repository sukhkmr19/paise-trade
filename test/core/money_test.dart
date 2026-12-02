import 'package:flutter_test/flutter_test.dart';
import 'package:paise_trade/core/money.dart';

void main() {
  group('PaiseMoney Tests', () {
    test('Stores integer paise only', () {
      const m1 = PaiseMoney.fromPaise(294535);
      expect(m1.paise, equals(294535));
      expect(m1.format(), '₹2,945.35');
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
      const a = PaiseMoney.fromPaise(10000);
      const b = PaiseMoney.fromPaise(5000);

      expect((a + b).paise, equals(15000));
      expect((a - b).paise, equals(5000));
      expect((a * 3).paise, equals(30000));
      expect((a ~/ 4).paise, equals(2500));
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
