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
class Order extends Equatable {
  /// Upper bound on shares per order. Keeps qty x price far inside the
  /// exact-integer range on every platform (2^53 on web), so order value
  /// can never overflow or lose precision.
  static const int maxQuantity = 1000000;

  /// Upper bound on a per-share price: Rs 1 crore.
  static const int maxPricePaise = 1000000000;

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

  /// Realized P&L of a sell in integer paise: sell value minus the average
  /// cost removed from the holding. Always null for buys.
  final int? realizedPnlPaise;

  /// Creates an immutable [Order] record.
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.pricePaise,
    required this.timestamp,
    this.realizedPnlPaise,
  });

  /// The total transaction value of this order in integer paise.
  ///
  /// Formula: `quantity * pricePaise`.
  int get totalValuePaise => quantity * pricePaise;

  /// Sum of realized P&L across [orders] (buys contribute nothing).
  static int totalRealizedPaise(Iterable<Order> orders) =>
      orders.fold(0, (a, o) => a + (o.realizedPnlPaise ?? 0));

  @override
  List<Object?> get props => [
    id,
    symbol,
    side,
    quantity,
    pricePaise,
    timestamp,
    realizedPnlPaise,
  ];
}
