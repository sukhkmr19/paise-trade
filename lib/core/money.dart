/// Represents money in Indian Rupees, stored internally as integer paise.
/// E.g. ₹2,945.35 = 294535 paise.
class PaiseMoney implements Comparable<PaiseMoney> {
  final int paise;

  const PaiseMoney.fromPaise(this.paise);

  factory PaiseMoney.fromRupees(double rupees) {
    return PaiseMoney.fromPaise((rupees * 100).round());
  }

  double get rupees => paise / 100.0;

  /// Formats [paise] using Indian numbering (e.g. `₹10,00,000.00`,
  /// `-₹2,945.35`) in pure integer arithmetic.
  ///
  /// Avoids `intl`'s `NumberFormat` per-call state-machine & double conversions
  /// on high-frequency tick hot paths.
  static String formatPaise(int paise) {
    final neg = paise < 0;
    final abs = neg ? -paise : paise;
    final p = abs % 100;
    final whole = abs ~/ 100;
    final pStr = p < 10 ? '0$p' : '$p';
    final prefix = neg ? '-₹' : '₹';
    if (whole < 1000) return '$prefix$whole.$pStr';

    final lastThree = (whole % 1000).toString().padLeft(3, '0');
    var rem = whole ~/ 1000;
    var grouped = lastThree;
    while (rem >= 100) {
      final pair = (rem % 100).toString().padLeft(2, '0');
      grouped = '$pair,$grouped';
      rem ~/= 100;
    }
    return '$prefix$rem,$grouped.$pStr';
  }

  /// Formats paise as Indian currency (e.g. ₹2,945.35).
  String format() => formatPaise(paise);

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
