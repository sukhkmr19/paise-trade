import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/domain/wallet.dart';
import 'package:trading_app/features/portfolio/data/portfolio_json.dart';

void main() {
  group('Holding Tests', () {
    test('Calculates avgCostPaise, currentValuePaise, and unrealizedPnL accurately', () {
      // 10 shares @ ₹2,945.35 = 2,945,350 paise
      const holding = Holding(
        symbol: 'RELIANCE',
        quantity: 10,
        totalCostPaise: 2945350,
      );

      expect(holding.avgCostPaise, equals(294535)); // ₹2,945.35

      // Live price: ₹3,000.00 = 300,000 paise
      const liveLtp = 300000;
      expect(holding.currentValuePaise(liveLtp), equals(3000000)); // ₹30,000.00
      expect(holding.unrealizedPnLPaise(liveLtp), equals(54650)); // ₹546.50
      expect(
        holding.unrealizedPnLPercent(liveLtp),
        closeTo(1.855, 0.001),
      );
    });

    test('Holding JSON serialization & deserialization', () {
      const holding = Holding(
        symbol: 'TCS',
        quantity: 5,
        totalCostPaise: 2000000,
      );

      final json = holding.toJson();
      final decoded = HoldingJson.fromJson(json);

      expect(decoded, equals(holding));
    });
  });

  group('Order Tests', () {
    test('Calculates totalValuePaise and handles JSON serialization', () {
      final now = DateTime.now();
      final order = Order(
        id: 'ord_123',
        symbol: 'INFY',
        side: OrderSide.buy,
        quantity: 20,
        pricePaise: 180000, // ₹1,800.00
        timestamp: now,
      );

      expect(order.totalValuePaise, equals(3600000)); // ₹36,000.00

      final json = order.toJson();
      final decoded = OrderJson.fromJson(json);

      expect(decoded.id, equals(order.id));
      expect(decoded.symbol, equals(order.symbol));
      expect(decoded.side, equals(order.side));
      expect(decoded.quantity, equals(order.quantity));
      expect(decoded.pricePaise, equals(order.pricePaise));
      expect(decoded.totalValuePaise, equals(order.totalValuePaise));
    });
  });

  group('Wallet Tests', () {
    test('Default balance is ₹10,00,000.00 (100,000,000 paise)', () {
      const wallet = Wallet();
      expect(wallet.balancePaise, equals(100000000));

      final json = wallet.toJson();
      final decoded = WalletJson.fromJson(json);
      expect(decoded, equals(wallet));
    });
  });
}
