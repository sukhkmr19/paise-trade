import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/theme/app_colors.dart';

/// Centralized Typography System Tokens for **ApexTrader**.
/// Provides consistent text styles, font sizes, weights, and tabular number formatting across all screens.
abstract class AppTypography {
  /// Heading 1 - Screen Titles (24px, Bold)
  static const TextStyle h1 = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
    letterSpacing: -0.5,
  );

  /// Heading 2 - Section & Card Titles (20px, Bold)
  static const TextStyle h2 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.bold,
    color: AppColors.textPrimary,
    letterSpacing: -0.3,
  );

  /// Heading 3 - Tile & Subheader Titles (16px, SemiBold)
  static const TextStyle h3 = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.textPrimary,
  );

  /// Body Large - Primary List Item Text (16px, Regular)
  static const TextStyle bodyLarge = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.normal,
    color: AppColors.textPrimary,
  );

  /// Body Medium - Standard Content Text (14px, Regular)
  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.normal,
    color: AppColors.textSecondary,
  );

  /// Body Small - Secondary Descriptions (12px, Regular)
  static const TextStyle bodySmall = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.normal,
    color: AppColors.textSecondary,
  );

  /// Caption - Smallest Info Labels (11px, Muted)
  static const TextStyle caption = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.normal,
    color: AppColors.textMuted,
  );

  /// Applies [FontFeature.tabularFigures] to ensure digits don't jump horizontally during fast price updates.
  static TextStyle tabular(TextStyle baseStyle) {
    return baseStyle.copyWith(
      fontFeatures: [
        const FontFeature.tabularFigures(),
      ],
    );
  }
}
