import 'package:material_ui/material_ui.dart';

/// Colour tokens. Components reference these roles, never raw hex.
///
/// Direction: clean, high-contrast light trading UI. Crisp white surfaces
/// separated by light hairlines; emerald green and coral red are reserved
/// for price direction, Buy/Sell actions, and P&L only.
abstract class AppColors {
  // Surfaces (light canvas & cards)
  static const Color background = Color(0xFFFFFFFF);
  static const Color cardSurface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF8F9FB);
  static const Color surfaceRaised = Color(0xFFF3F4F6); // inputs, chips
  static const Color modalSurface = Color(0xFFFFFFFF); // sheets

  // Lines
  static const Color border = Color(0xFFECEDEF); // hairlines, dividers
  static const Color borderStrong = Color(0xFFD5D9E0); // input/card outlines

  // Text (verified AA contrast on white and surfaceRaised)
  static const Color textPrimary = Color(0xFF1B1E28);
  static const Color textSecondary = Color(0xFF525866);
  static const Color textMuted = Color(0xFF646B78);

  // Brand / action (indigo-blue so navigation/actions stay distinct from gain/loss)
  static const Color primary = Color(0xFF5367FF);
  static const Color primaryAccent = Color(0xFF3E52E8);
  static const Color primarySubtle = Color(0x145367FF);
  static const Color onPrimary = Color(0xFFFFFFFF);

  // Market direction
  static const Color gain = Color(0xFF00A87E);
  static const Color loss = Color(0xFFDF4730);
  static const Color gainSubtle = Color(0x1A00A87E); // 10% mint fill
  static const Color lossSubtle = Color(0x1ADF4730); // 10% coral fill

  // Feedback
  static const Color warning = Color(0xFFD97706);
  static const Color error = loss;

  /// Direction colour for a signed value; neutral for zero.
  static Color forSign(num v) => v > 0 ? gain : (v < 0 ? loss : textSecondary);
}
