import 'package:paise_trade/features/portfolio/domain/order.dart';
import 'package:paise_trade/features/portfolio/domain/order_rejection.dart';

export 'package:paise_trade/features/portfolio/domain/order_rejection.dart';

/// Single source of order validation, used by the ticket UI (inline errors)
/// and again at submit time with the price of that instant.
class OrderValidator {
  const OrderValidator();

  static const int maxQuantity = Order.maxQuantity;

  /// Returns null when the order is valid.
  OrderRejection? validate({
    required OrderSide side,
    required int quantity,
    required int ltpPaise,
    required int balancePaise,
    required int heldQuantity,
  }) {
    if (quantity <= 0 || quantity > maxQuantity) {
      return const InvalidQuantity();
    }
    if (side == OrderSide.buy) {
      final required = quantity * ltpPaise;
      if (required > balancePaise) {
        return InsufficientBalance(
          availablePaise: balancePaise,
          requiredPaise: required,
        );
      }
    } else if (quantity > heldQuantity) {
      return InsufficientHolding(heldQuantity: heldQuantity);
    }
    return null;
  }
}
