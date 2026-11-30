import 'package:intl/intl.dart';

/// Represents money in Indian Rupees, stored internally as integer paise.
/// E.g. ₹2,945.35 = 294535 paise.
class PaiseMoney implements Comparable<PaiseMoney> {
  final int paise;

  const PaiseMoney.fromPaise(this.paise);

  factory PaiseMoney.fromRupees(double rupees) {
    return PaiseMoney.fromPaise((rupees * 100).round());
  }

  double get rupees => paise / 100.0;

  /// Formats paise as Indian currency (e.g. ₹2,945.35).
  // One shared formatter: format() runs several times per tick, so it must
  // not allocate a NumberFormat each call.
  static final NumberFormat _inr = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  String format() => _inr.format(rupees);

  PaiseMoney operator +(PaiseMoney other) =>
      PaiseMoney.fromPaise(paise + other.paise);

  PaiseMoney operator -(PaiseMoney other) =>
      PaiseMoney.fromPaise(paise - other.paise);

  PaiseMoney operator *(int qty) => PaiseMoney.fromPaise(paise * qty);

  PaiseMoney operator ~/(int qty) => PaiseMoney.fromPaise(paise ~/ qty);

  bool operator <(PaiseMoney other) => paise < other.paise;

  bool operator >(PaiseMoney other) => paise > other.paise;

  bool operator <=(PaiseMoney other) => paise <= other.paise;

  bool operator >=(PaiseMoney other) => paise >= other.paise;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PaiseMoney &&
          runtimeType == other.runtimeType &&
          paise == other.paise);

  @override
  int get hashCode => paise.hashCode;

  @override
  int compareTo(PaiseMoney other) => paise.compareTo(other.paise);

  @override
  String toString() => format();
}
