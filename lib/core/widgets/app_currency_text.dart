import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_typography.dart';

/// Common Reusable Currency Display Text Component for **ApexTrader**.
///
/// Features:
/// - Accepts integer [paise] and automatically formats using [PaiseMoney].
/// - Automatically applies [FontFeature.tabularFigures] so numerical digits align perfectly without jumping on price ticks.
/// - Configurable color coloring (Green for gains, Red for losses when [colorize] is true).
class AppCurrencyText extends StatelessWidget {
  final int paise;
  final TextStyle? style;
  final bool colorize;
  final bool showPlusSign;

  const AppCurrencyText({
    super.key,
    required this.paise,
    this.style,
    this.colorize = false,
    this.showPlusSign = false,
  });

  @override
  Widget build(BuildContext context) {
    final isPositive = paise > 0;
    final isNegative = paise < 0;

    Color? textColor;
    if (colorize) {
      textColor = isPositive
          ? AppColors.gain
          : (isNegative ? AppColors.loss : AppColors.textPrimary);
    }

    final baseStyle = style ?? AppTypography.h3;
    final effectiveStyle = AppTypography.tabular(
      baseStyle.copyWith(color: textColor ?? baseStyle.color),
    );

    final formattedText = PaiseMoney.fromPaise(paise.abs()).format();
    final signText = isPositive && showPlusSign ? '+' : (isNegative ? '-' : '');

    return Text(
      '$signText$formattedText',
      style: effectiveStyle,
    );
  }
}
