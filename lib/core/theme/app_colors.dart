import 'package:material_ui/material_ui.dart';

/// Colour tokens. Components reference these roles, never raw hex.
///
/// Direction: calm, dense, dark "terminal-lite". Neutral surfaces separated by
/// hairlines; green/red are reserved for price direction and P&L only, so
/// colour always carries meaning.
abstract class AppColors {
  // Surfaces (darkest -> lightest)
  static const Color background = Color(0xFF0D0F12);
  static const Color cardSurface = Color(0xFF14171B); // panels, summary
  static const Color surfaceRaised = Color(0xFF1B1F24); // inputs, chips
  static const Color modalSurface = Color(0xFF15181C); // sheets

  // Lines
  static const Color border = Color(0xFF242930); // hairlines, dividers
  static const Color borderStrong = Color(0xFF323842); // input outlines

  // Text
  static const Color textPrimary = Color(0xFFE7E9EC);
  static const Color textSecondary = Color(0xFF9AA1AB);
  static const Color textMuted = Color(
    0xFF838C98,
  ); // >= 4.5:1 on all surfaces (AA)

  // Brand / action (neutral blue so it never reads as gain or loss)
  static const Color primary = Color(0xFF4C8DFF);
  static const Color primaryAccent = Color(0xFF7AAAFF);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // Market direction
  static const Color gain = Color(0xFF26C281);
  static const Color loss = Color(0xFFF2545B);
  static const Color gainSubtle = Color(0x2626C281); // 15% for pills/flash
  static const Color lossSubtle = Color(0x26F2545B);

  // Feedback
  static const Color warning = Color(0xFFF5B748);
  static const Color error = loss;

  /// Direction colour for a signed value; neutral for zero.
  static Color forSign(num v) => v > 0 ? gain : (v < 0 ? loss : textSecondary);
}
