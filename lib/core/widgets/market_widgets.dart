import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/core/theme/app_typography.dart';

/// Formats a signed paise amount as "+₹31.10" / "-₹54.20" / "₹0.00".
String signedRupees(int paise) {
  final sign = paise > 0 ? '+' : (paise < 0 ? '-' : '');
  return '$sign${PaiseMoney.fromPaise(paise.abs()).format()}';
}

/// Formats a percent with explicit sign and 2 decimals: "+1.06%".
String signedPercent(double pct) {
  final sign = pct > 0 ? '+' : (pct < 0 ? '-' : '');
  return '$sign${pct.abs().toStringAsFixed(2)}%';
}

/// "+₹31.10 (+1.06%)" coloured by direction. Direction is also carried by
/// the sign, so it does not rely on colour alone.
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
    return Text(
      showAmount ? '${signedRupees(changePaise)}  $pct' : pct,
      maxLines: 1,
      style: style.copyWith(color: color),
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
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(1, y), Offset(size.width - 1, y), track);
    final x = 1 + (size.width - 2) * t;
    canvas.drawCircle(Offset(x, y), 3, Paint()..color = AppColors.textPrimary);
  }

  @override
  bool shouldRepaint(_RangePainter old) => old.t != t;
}

/// Small pulsing-free "live" indicator (static dot; no gratuitous motion).
class LiveDot extends StatelessWidget {
  final String label;
  const LiveDot({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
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
        const SizedBox(width: AppSpace.xs + 2),
        Text(
          label.toUpperCase(),
          style: AppTypography.overline.copyWith(color: AppColors.gain),
        ),
      ],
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
