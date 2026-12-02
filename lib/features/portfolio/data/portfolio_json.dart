import 'package:paise_trade/core/constants.dart';
import 'package:paise_trade/features/portfolio/domain/holding.dart';
import 'package:paise_trade/features/portfolio/domain/order.dart';
import 'package:paise_trade/features/portfolio/domain/wallet.dart';

/// JSON mapping for portfolio entities. Lives in the data layer so the
/// domain entities stay free of any persistence format.
extension HoldingJson on Holding {
  Map<String, dynamic> toJson() => {
    'symbol': symbol,
    'quantity': quantity,
    'totalCostPaise': totalCostPaise,
  };

  static Holding fromJson(Map<String, dynamic> json) => Holding(
    symbol: json['symbol'] as String,
    quantity: json['quantity'] as int,
    totalCostPaise: json['totalCostPaise'] as int,
  );
}

extension OrderJson on Order {
  Map<String, dynamic> toJson() => {
    'id': id,
    'symbol': symbol,
    'side': side.name,
    'quantity': quantity,
    'pricePaise': pricePaise,
    'timestamp': timestamp.toUtc().toIso8601String(),
    if (realizedPnlPaise != null) 'realizedPnlPaise': realizedPnlPaise,
  };

  static Order fromJson(Map<String, dynamic> json) => Order(
    id: json['id'] as String,
    symbol: json['symbol'] as String,
    // Unknown side is corrupt data, not a silent "buy".
    side: OrderSide.values.byName(json['side'] as String),
    quantity: json['quantity'] as int,
    pricePaise: json['pricePaise'] as int,
    timestamp: DateTime.parse(json['timestamp'] as String).toLocal(),
    realizedPnlPaise: json['realizedPnlPaise'] as int?,
  );
}

extension WalletJson on Wallet {
  Map<String, dynamic> toJson() => {'balancePaise': balancePaise};

  static Wallet fromJson(Map<String, dynamic> json) => Wallet(
    balancePaise:
        json['balancePaise'] as int? ?? AppConstants.startingWalletBalancePaise,
  );
}
