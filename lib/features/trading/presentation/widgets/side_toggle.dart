import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/core/theme/app_typography.dart';

/// Two-segment Buy / Sell control. Selected side gets its direction colour;
/// the label also changes weight, so it does not rely on colour alone.
class SideToggle extends StatelessWidget {
  final bool isBuy;
  final String buyLabel;
  final String sellLabel;
  final ValueChanged<bool> onChanged;

  const SideToggle({
    super.key,
    required this.isBuy,
    required this.buyLabel,
    required this.sellLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    Widget seg(String label, bool buy) {
      final selected = isBuy == buy;
      final color = buy ? AppColors.gain : AppColors.loss;
      return Expanded(
        child: Semantics(
          selected: selected,
          button: true,
          child: GestureDetector(
            onTap: () => onChanged(buy),
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? color : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.md - 2),
              ),
              child: Text(
                label,
                style: AppTypography.h3.copyWith(
                  color: selected
                      ? AppColors.background
                      : AppColors.textSecondary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(children: [seg(buyLabel, true), seg(sellLabel, false)]),
    );
  }
}
