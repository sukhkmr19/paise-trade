import 'package:material_ui/material_ui.dart';

/// Centralized Design System Color Tokens for **ApexTrader**.
/// Adheres to OOP Encapsulation by providing a single source of truth for application colors.
abstract class AppColors {
  // Brand Primary & Accents
  static const Color primary = Color(0xFF0F6E56);
  static const Color primaryAccent = Color(0xFF5FC9A6);

  // Backgrounds & Surfaces
  static const Color background = Color(0xFF161614);
  static const Color cardSurface = Color(0xFF1F1F1C);
  static const Color modalSurface = Color(0xFF262622);

  // Trading Sentiment Colors
  static const Color gain = Color(0xFF5FC9A6);
  static const Color loss = Color(0xFFF08A70);

  // Text Colors
  static const Color textPrimary = Color(0xFFECEBE6);
  static const Color textSecondary = Color(0xFFA29F96);
  static const Color textMuted = Color(0xFF6A675F);

  // Divider & Border
  static const Color border = Color(0xFF34332E);
}
