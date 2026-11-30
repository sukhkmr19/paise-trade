import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/trading/domain/order_validator.dart';

void main() {
  const v = OrderValidator();
  OrderRejection? run(
    OrderSide side,
    int qty, {
    int ltp = 10000,
    int bal = 50000,
    int held = 3,
  }) => v.validate(
    side: side,
    quantity: qty,
    ltpPaise: ltp,
    balancePaise: bal,
    heldQuantity: held,
  );

  test('zero and negative quantity are rejected', () {
    expect(run(OrderSide.buy, 0), isA<InvalidQuantity>());
    expect(run(OrderSide.sell, -1), isA<InvalidQuantity>());
  });

  test('buy above balance is rejected with exact paise amounts', () {
    final r = run(OrderSide.buy, 6) as InsufficientBalance;
    expect(r.requiredPaise, 60000);
    expect(r.availablePaise, 50000);
  });

  test('buy exactly equal to balance is allowed', () {
    expect(run(OrderSide.buy, 5), isNull);
  });

  test('sell more than held is rejected; sell all is allowed', () {
    expect(run(OrderSide.sell, 4), isA<InsufficientHolding>());
    expect(run(OrderSide.sell, 3), isNull);
  });

  test('#46 absurd quantities are rejected before any multiplication', () {
    expect(
      run(OrderSide.buy, Order.maxQuantity + 1, bal: 1 << 62),
      isA<InvalidQuantity>(),
    );
    // 2^62 shares would wrap negative on 64-bit int and pass a naive check.
    expect(
      run(OrderSide.buy, 1 << 62, ltp: 4, bal: 10),
      isA<InvalidQuantity>(),
    );
    expect(run(OrderSide.buy, Order.maxQuantity, ltp: 1, bal: 1 << 40), isNull);
  });
}
