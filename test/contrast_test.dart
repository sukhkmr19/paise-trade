import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/theme/app_colors.dart';

double _lum(Color c) {
  double ch(double v) =>
      v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double contrast(Color a, Color b) {
  final la = _lum(a), lb = _lum(b);
  return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
}

/// Review #74: every text colour meets WCAG AA (4.5:1) on every surface.
void main() {
  const surfaces = {
    'background': AppColors.background,
    'cardSurface': AppColors.cardSurface,
    'modalSurface': AppColors.modalSurface,
    'surfaceRaised': AppColors.surfaceRaised,
  };
  const texts = {
    'textPrimary': AppColors.textPrimary,
    'textSecondary': AppColors.textSecondary,
    'textMuted': AppColors.textMuted,
    'gain': AppColors.gain,
    'loss': AppColors.loss,
    'primaryAccent': AppColors.primaryAccent,
  };
  for (final s in surfaces.entries) {
    for (final t in texts.entries) {
      test('${t.key} on ${s.key} >= 4.5:1', () {
        expect(contrast(t.value, s.value), greaterThanOrEqualTo(4.5));
      });
    }
  }
}
