import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/features/portfolio/models/holding_model.dart';
import 'package:trading_app/features/portfolio/models/order_model.dart';
import 'package:trading_app/features/portfolio/models/wallet_model.dart';

void main() {
  group('HoldingModel Tests', () {
    test('Calculates avgCostPaise, currentValuePaise, and unrealizedPnL accurately', () {
      // 10 shares @ ₹2,945.35 = 2,945,350 paise
      const holding = HoldingModel(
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

    test('HoldingModel JSON serialization & deserialization', () {
      const holding = HoldingModel(
        symbol: 'TCS',
        quantity: 5,
        totalCostPaise: 2000000,
      );

      final json = holding.toJson();
      final decoded = HoldingModel.fromJson(json);

      expect(decoded, equals(holding));
    });
  });

  group('OrderModel Tests', () {
    test('Calculates totalValuePaise and handles JSON serialization', () {
      final now = DateTime.now();
      final order = OrderModel(
        id: 'ord_123',
        symbol: 'INFY',
        side: OrderSide.buy,
        quantity: 20,
        pricePaise: 180000, // ₹1,800.00
        timestamp: now,
      );

      expect(order.totalValuePaise, equals(3600000)); // ₹36,000.00

      final json = order.toJson();
      final decoded = OrderModel.fromJson(json);

      expect(decoded.id, equals(order.id));
      expect(decoded.symbol, equals(order.symbol));
      expect(decoded.side, equals(order.side));
      expect(decoded.quantity, equals(order.quantity));
      expect(decoded.pricePaise, equals(order.pricePaise));
      expect(decoded.totalValuePaise, equals(order.totalValuePaise));
    });
  });

  group('WalletModel Tests', () {
    test('Default balance is ₹10,00,000.00 (100,000,000 paise)', () {
      const wallet = WalletModel();
      expect(wallet.balancePaise, equals(100000000));

      final json = wallet.toJson();
      final decoded = WalletModel.fromJson(json);
      expect(decoded, equals(wallet));
    });
  });
}
