import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paise_trade/core/money.dart';
import 'package:paise_trade/core/theme/app_colors.dart';
import 'package:paise_trade/core/theme/app_spacing.dart';
import 'package:paise_trade/core/theme/app_typography.dart';

/// Formats a signed paise amount as "+₹31.10" / "-₹54.20" / "₹0.00".
String signedRupees(int paise) {
  final sign = paise > 0 ? '+' : (paise < 0 ? '-' : '');
  return '$sign${PaiseMoney.fromPaise(paise.abs()).format()}';
}

/// Formats a percent with explicit sign and 2 decimals: "+1.06%".
String signedPercent(double pct) {
  final text = pct.abs().toStringAsFixed(2);
  // A change that rounds to 0.00 gets no sign, never "-0.00%".
  final sign = text == '0.00' ? '' : (pct > 0 ? '+' : '-');
  return '$sign$text%';
}

/// Directional triangle arrow ("▲" for positive, "▼" for negative).
///
/// Use [DirectionArrow.vector] inside high-frequency animations such as
/// [FlashCell] so colour fades repaint a lightweight vector path instead of
/// re-laying out text glyphs on every frame.
class DirectionArrow extends StatelessWidget {
  final int direction;
  final Color? color;
  final double size;
  final bool _vector;

  const DirectionArrow({
    super.key,
    required this.direction,
    this.color,
    this.size = 11,
  }) : _vector = false;

  const DirectionArrow.vector({
    super.key,
    required this.direction,
    this.color,
    this.size = 11,
  }) : _vector = true;

  @override
  Widget build(BuildContext context) {
    if (direction == 0) return const SizedBox.shrink();
    final c = color ?? AppColors.forSign(direction);
    if (_vector) {
      return SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _DirectionTrianglePainter(up: direction > 0, color: c),
        ),
      );
    }
    return Text(
      direction > 0 ? '▲' : '▼',
      style: TextStyle(
        fontSize: size,
        height: 1,
        fontWeight: FontWeight.w700,
        color: c,
      ),
    );
  }
}

class _DirectionTrianglePainter extends CustomPainter {
  final bool up;
  final Color color;

  const _DirectionTrianglePainter({required this.up, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final insetX = w * 0.08;
    final insetY = h * 0.14;
    final path = up
        ? (Path()
            ..moveTo(w / 2, insetY)
            ..lineTo(w - insetX, h - insetY)
            ..lineTo(insetX, h - insetY)
            ..close())
        : (Path()
            ..moveTo(insetX, insetY)
            ..lineTo(w - insetX, insetY)
            ..lineTo(w / 2, h - insetY)
            ..close());
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_DirectionTrianglePainter old) =>
      old.up != up || old.color != color;
}

/// Compact rounded stock emblem with two-letter monogram and a soft tonal tint.
class StockEmblem extends StatelessWidget {
  final String symbol;
  final double size;

  const StockEmblem({super.key, required this.symbol, this.size = 36});

  static const _palette = [
    Color(0xFF00A87E),
    Color(0xFF5367FF),
    Color(0xFF0E7490),
    Color(0xFF6D28D9),
    Color(0xFFEA580C),
    Color(0xFF0369A1),
  ];

  @override
  Widget build(BuildContext context) {
    final tint = _palette[symbol.hashCode.abs() % _palette.length];
    final code = symbol.length >= 2 ? symbol.substring(0, 2) : symbol;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(color: tint.withValues(alpha: 0.2)),
      ),
      child: Text(
        code,
        style: TextStyle(
          fontSize: size * 0.34,
          fontWeight: FontWeight.w700,
          color: tint,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

/// "+₹31.10 (+1.06%)" coloured by direction with an explicit up/down arrow.
class ChangeText extends StatelessWidget {
  final int changePaise;
  final double changePercent;
  final TextStyle style;
  final bool showAmount;

  const ChangeText({
    super.key,
    required this.changePaise,
    required this.changePercent,
    this.style = AppTypography.numSmall,
    this.showAmount = true,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppColors.forSign(changePaise);
    final pct = signedPercent(changePercent);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (changePaise != 0) ...[
          DirectionArrow(direction: changePaise, color: color, size: 9),
          const SizedBox(width: 3),
        ],
        Text(
          showAmount ? '${signedRupees(changePaise)}  $pct' : pct,
          maxLines: 1,
          style: style.copyWith(color: color),
        ),
      ],
    );
  }
}

/// Filled pill with the percent change; used where the number must pop.
class ChangePill extends StatelessWidget {
  final double percent;
  final int sign;
  const ChangePill({super.key, required this.percent, required this.sign});

  @override
  Widget build(BuildContext context) {
    final fg = AppColors.forSign(sign);
    final bg = sign > 0
        ? AppColors.gainSubtle
        : (sign < 0 ? AppColors.lossSubtle : AppColors.surfaceRaised);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        signedPercent(percent),
        style: AppTypography.numSmall.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Thin day-range bar (low .. high) with a marker at the LTP.
/// Dense, glanceable replacement for "H: ... L: ..." text.
class DayRangeBar extends StatelessWidget {
  final int lowPaise;
  final int highPaise;
  final int ltpPaise;
  final double width;

  const DayRangeBar({
    super.key,
    required this.lowPaise,
    required this.highPaise,
    required this.ltpPaise,
    this.width = 56,
  });

  @override
  Widget build(BuildContext context) {
    // Not `clamp(1, 1 << 62)`: on web `1 << 62` is 0 (32-bit shifts).
    final span = highPaise - lowPaise < 1 ? 1 : highPaise - lowPaise;
    final t = ((ltpPaise - lowPaise) / span).clamp(0.0, 1.0);
    return Semantics(
      label: context.l10n.dayRangeLabel(
        PaiseMoney.fromPaise(lowPaise).format(),
        PaiseMoney.fromPaise(highPaise).format(),
      ),
      child: SizedBox(
        width: width,
        height: 10,
        child: CustomPaint(painter: _RangePainter(t)),
      ),
    );
  }
}

class _RangePainter extends CustomPainter {
  final double t;
  _RangePainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final track = Paint()
      ..color = AppColors.borderStrong
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(1, y), Offset(size.width - 1, y), track);
    final x = 1 + (size.width - 2) * t;
    final fill = Paint()
      ..color = AppColors.gain
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(1, y), Offset(x, y), fill);
    canvas.drawCircle(
      Offset(x, y),
      3.2,
      Paint()..color = AppColors.textPrimary,
    );
  }

  @override
  bool shouldRepaint(_RangePainter old) => old.t != t;
}

/// Full-width low..high performance slider indicator with a dark pointer arrow,
/// styled after modern equity detail views without any chart.
class PerformanceRangeTrack extends StatelessWidget {
  final int lowPaise;
  final int highPaise;
  final int ltpPaise;

  const PerformanceRangeTrack({
    super.key,
    required this.lowPaise,
    required this.highPaise,
    required this.ltpPaise,
  });

  @override
  Widget build(BuildContext context) {
    final span = highPaise - lowPaise < 1 ? 1 : highPaise - lowPaise;
    final t = ((ltpPaise - lowPaise) / span).clamp(0.0, 1.0);
    return SizedBox(
      height: 18,
      width: double.infinity,
      child: CustomPaint(painter: _PerformanceTrackPainter(t)),
    );
  }
}

class _PerformanceTrackPainter extends CustomPainter {
  final double t;
  const _PerformanceTrackPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    const lineY = 5.0;
    final track = Paint()
      ..color = AppColors.gain
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      const Offset(4, lineY),
      Offset(size.width - 4, lineY),
      track,
    );

    final x = 4 + (size.width - 8) * t;
    final tri = Path()
      ..moveTo(x, lineY + 3.5)
      ..lineTo(x - 5, lineY + 11.5)
      ..lineTo(x + 5, lineY + 11.5)
      ..close();
    canvas.drawPath(tri, Paint()..color = AppColors.textPrimary);
  }

  @override
  bool shouldRepaint(_PerformanceTrackPainter old) => old.t != t;
}

/// Small static "live" badge without motion.
class LiveDot extends StatelessWidget {
  final String label;
  const LiveDot({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.gainSubtle,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: AppColors.gain,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppSpace.xs + 1),
          Text(
            label.toUpperCase(),
            style: AppTypography.overline.copyWith(
              color: AppColors.gain,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

/// Uppercase column/section header used above dense lists.
class ListHeader extends StatelessWidget {
  final String left;
  final String? right;
  final EdgeInsetsGeometry padding;

  const ListHeader({
    super.key,
    required this.left,
    this.right,
    this.padding = const EdgeInsets.fromLTRB(
      AppSpace.gutter,
      AppSpace.md,
      AppSpace.gutter,
      AppSpace.sm,
    ),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text(
              left.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.overline,
            ),
          ),
          if (right != null) ...[
            const SizedBox(width: AppSpace.sm),
            Flexible(
              child: Align(
                alignment: Alignment.centerRight,
                child: Text(
                  right!.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: AppTypography.overline,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Returns whether horizontal numeric layouts should use tight/scale-down mode
/// (narrow phones <360dp or accessibility text scaling >1.2x).
bool isCompactMetrics(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 12 ||
    MediaQuery.sizeOf(context).width < 360;

/// Wraps [child] in [FittedBox] only when compact/large-text scaling is
/// needed, avoiding dry-layout overhead on standard 1.0x viewports.
class ScaleDownIfTight extends StatelessWidget {
  final AlignmentGeometry alignment;
  final Widget child;

  const ScaleDownIfTight({
    super.key,
    this.alignment = Alignment.center,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    if (!isCompactMetrics(context)) return child;
    return FittedBox(fit: BoxFit.scaleDown, alignment: alignment, child: child);
  }
}

/// On standard screens lets a right-hand `Row` child take its natural width
/// alongside an [Expanded] left child (zero `FittedBox` / flex overhead); on
/// compact/large-text screens caps and scales it down cleanly.
Widget compactFlexibleRight({
  required BuildContext context,
  required Widget child,
  AlignmentGeometry alignment = Alignment.centerRight,
  int flex = 1,
}) {
  if (!isCompactMetrics(context)) return child;
  return Flexible(
    flex: flex,
    child: Align(
      alignment: alignment,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: alignment,
        child: child,
      ),
    ),
  );
}

/// BUY / SELL pill. Colour plus the word itself (not colour alone).
class SidePill extends StatelessWidget {
  final bool isBuy;
  final String label;
  const SidePill({super.key, required this.isBuy, required this.label});

  @override
  Widget build(BuildContext context) {
    final c = isBuy ? AppColors.gain : AppColors.loss;
    return Container(
      width: 44,
      padding: const EdgeInsets.symmetric(vertical: 3),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isBuy ? AppColors.gainSubtle : AppColors.lossSubtle,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Text(
        label,
        style: AppTypography.overline.copyWith(color: c, letterSpacing: 0.6),
      ),
    );
  }
}
