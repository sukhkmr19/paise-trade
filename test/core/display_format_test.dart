import 'package:flutter_test/flutter_test.dart';
import 'package:paise_trade/core/widgets/market_widgets.dart';
import 'package:paise_trade/features/trading/presentation/widgets/quantity_stepper.dart';

void main() {
  test('a change that rounds to zero has no sign', () {
    expect(signedPercent(-0.003), '0.00%');
    expect(signedPercent(0.004), '0.00%');
    expect(signedPercent(-0.01), '-0.01%');
    expect(signedPercent(1.255), '+1.25%');
  });

  test('quantity drops leading zeros but keeps a lone zero', () {
    String run(String text) => stripLeadingZeros
        .formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: text))
        .text;
    expect(run('025'), '25');
    expect(run('0007'), '7');
    expect(run('0'), '0');
    expect(run('10'), '10');
  });
}
