import 'package:equatable/equatable.dart';

/// Specifies the trade direction side of an order execution.
enum OrderSide {
  /// Buy order direction.
  buy,

  /// Sell order direction.
  sell,
}

/// Represents an executed trade order in the user's order history.
///
/// Contains immutable details of the trade including unique [id], target stock [symbol],
/// execution [side], share [quantity], execution [pricePaise], and [timestamp].
class OrderModel extends Equatable {
  /// Unique identifier for the order (e.g. timestamp or UUID).
  final String id;

  /// The stock symbol ticker traded (e.g. "RELIANCE").
  final String symbol;

  /// Order direction side ([OrderSide.buy] or [OrderSide.sell]).
  final OrderSide side;

  /// Quantity of shares executed in this order.
  final int quantity;

  /// Price per share at execution in integer paise.
  final int pricePaise;

  /// Timestamp when the order was executed.
  final DateTime timestamp;

  /// Creates an immutable [OrderModel] record.
  const OrderModel({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.pricePaise,
    required this.timestamp,
  });

  /// The total transaction value of this order in integer paise.
  ///
  /// Formula: `quantity * pricePaise`.
  int get totalValuePaise => quantity * pricePaise;

  /// Serializes this [OrderModel] into a JSON map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'symbol': symbol,
      'side': side.name,
      'quantity': quantity,
      'pricePaise': pricePaise,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  /// Deserializes an [OrderModel] from a JSON map.
  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: json['id'] as String,
      symbol: json['symbol'] as String,
      side: json['side'] == 'sell' ? OrderSide.sell : OrderSide.buy,
      quantity: json['quantity'] as int,
      pricePaise: json['pricePaise'] as int,
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }

  @override
  List<Object?> get props => [
        id,
        symbol,
        side,
        quantity,
        pricePaise,
        timestamp,
      ];
}
