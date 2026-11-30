import 'package:trading_app/features/portfolio/domain/order.dart';

/// Why an order cannot be placed. Pure domain values; the UI maps them to
/// localized, rupee-formatted messages.
sealed class OrderRejection {
  const OrderRejection();
}

class InvalidQuantity extends OrderRejection {
  const InvalidQuantity();
}

class InsufficientBalance extends OrderRejection {
  final int availablePaise;
  final int requiredPaise;
  const InsufficientBalance({
    required this.availablePaise,
    required this.requiredPaise,
  });
}

class InsufficientHolding extends OrderRejection {
  final int heldQuantity;
  const InsufficientHolding({required this.heldQuantity});
}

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
