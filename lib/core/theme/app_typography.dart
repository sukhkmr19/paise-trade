import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/theme/app_colors.dart';

/// Type scale. One family (Roboto, ships with Flutter) with intent-based
/// sizes; every number uses tabular figures so digits never jitter.
abstract class AppTypography {
  static const _tab = [FontFeature.tabularFigures()];

  /// 30 - the single focal number on a screen (portfolio value, order value)
  static const TextStyle display = TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    letterSpacing: -0.6,
    height: 1.15,
    fontFeatures: _tab,
  );

  /// 22 - screen titles
  static const TextStyle h1 = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    letterSpacing: -0.4,
  );

  /// 18 - sheet / section titles
  static const TextStyle h2 = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    letterSpacing: -0.2,
  );

  /// 15 - row primary text (symbols, prices)
  static const TextStyle h3 = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
    letterSpacing: 0.1,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// 12.5 - secondary row text
  static const TextStyle bodySmall = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );

  /// 11 - uppercase overlines / column headers
  static const TextStyle overline = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    color: AppColors.textMuted,
    letterSpacing: 0.8,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w400,
    color: AppColors.textMuted,
  );

  /// Numbers in rows: 15, medium, tabular.
  static const TextStyle num = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    color: AppColors.textPrimary,
    fontFeatures: _tab,
  );

  /// Small numbers (change, qty x avg): 12.5, tabular.
  static const TextStyle numSmall = TextStyle(
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    color: AppColors.textSecondary,
    fontFeatures: _tab,
  );

  static TextStyle tabular(TextStyle base) => base.copyWith(fontFeatures: _tab);
}
