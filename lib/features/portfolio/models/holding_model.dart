import 'package:equatable/equatable.dart';

/// Represents a stock holding in the user's portfolio.
///
/// Stores the stock [symbol], total [quantity] of shares held, and the [totalCostPaise]
/// representing the cumulative purchase cost in integer paise.
///
/// All monetary values are maintained in integer paise to avoid double floating-point
/// precision errors in financial calculations.
class HoldingModel extends Equatable {
  /// The unique stock symbol ticker (e.g. "RELIANCE", "TCS").
  final String symbol;

  /// Total number of shares held for this stock. Must be greater than 0.
  final int quantity;

  /// Total cost paid for acquiring [quantity] shares in integer paise.
  final int totalCostPaise;

  /// Creates a immutable [HoldingModel] instance.
  const HoldingModel({
    required this.symbol,
    required this.quantity,
    required this.totalCostPaise,
  });

  /// The average acquisition cost per share in integer paise.
  ///
  /// Uses integer truncation (`~/`). Returns 0 if [quantity] is 0 or negative.
  int get avgCostPaise => quantity > 0 ? totalCostPaise ~/ quantity : 0;

  /// Calculates the current total market value of this holding in integer paise
  /// given the latest live price [ltpPaise].
  ///
  /// Formula: `quantity * ltpPaise`.
  int currentValuePaise(int ltpPaise) => quantity * ltpPaise;

  /// Calculates the unrealized profit or loss (P&L) in integer paise
  /// given the latest live price [ltpPaise].
  ///
  /// Formula: `currentValuePaise(ltpPaise) - totalCostPaise`.
  int unrealizedPnLPaise(int ltpPaise) =>
      currentValuePaise(ltpPaise) - totalCostPaise;

  /// Calculates the unrealized P&L percentage given the latest live price [ltpPaise].
  ///
  /// Formula: `((currentValuePaise - totalCostPaise) * 100.0) / totalCostPaise`.
  /// Returns 0.0 if [totalCostPaise] is 0 to avoid division by zero.
  double unrealizedPnLPercent(int ltpPaise) {
    if (totalCostPaise == 0) return 0.0;
    return (unrealizedPnLPaise(ltpPaise) * 100.0) / totalCostPaise;
  }

  /// Creates a copy of this [HoldingModel] with updated field values.
  HoldingModel copyWith({
    String? symbol,
    int? quantity,
    int? totalCostPaise,
  }) {
    return HoldingModel(
      symbol: symbol ?? this.symbol,
      quantity: quantity ?? this.quantity,
      totalCostPaise: totalCostPaise ?? this.totalCostPaise,
    );
  }

  /// Serializes this [HoldingModel] into a JSON map.
  Map<String, dynamic> toJson() {
    return {
      'symbol': symbol,
      'quantity': quantity,
      'totalCostPaise': totalCostPaise,
    };
  }

  /// Deserializes a [HoldingModel] from a JSON map.
  factory HoldingModel.fromJson(Map<String, dynamic> json) {
    return HoldingModel(
      symbol: json['symbol'] as String,
      quantity: json['quantity'] as int,
      totalCostPaise: json['totalCostPaise'] as int,
    );
  }

  @override
  List<Object?> get props => [symbol, quantity, totalCostPaise];
}
