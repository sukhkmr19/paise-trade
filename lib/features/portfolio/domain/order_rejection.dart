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

/// Thrown by the repository when an order fails the same rules the ticket
/// checks, e.g. because the balance changed between validation and submit.
class OrderRejectedException implements Exception {
  final OrderRejection rejection;
  const OrderRejectedException(this.rejection);

  @override
  String toString() => 'OrderRejectedException(${rejection.runtimeType})';
}
