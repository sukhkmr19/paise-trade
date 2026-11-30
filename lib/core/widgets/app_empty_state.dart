import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/core/theme/app_typography.dart';

/// Empty / error state: icon, title, guidance and an optional action.
///
/// Scrollable, so it never overflows on small, landscape or large-text
/// screens (review #73). The action icon is configurable (review #77).
class AppEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String? actionLabel;
  final IconData actionIcon;
  final VoidCallback? onActionPressed;
  final Color iconColor;

  const AppEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    this.actionLabel,
    this.actionIcon = Icons.add,
    this.onActionPressed,
    this.iconColor = AppColors.textMuted,
  });

  /// Error variant with a retry action.
  const AppEmptyState.error({
    super.key,
    required this.title,
    required this.description,
    required String retryLabel,
    required VoidCallback onRetry,
  }) : icon = Icons.cloud_off_outlined,
       actionLabel = retryLabel,
       actionIcon = Icons.refresh,
       onActionPressed = onRetry,
       iconColor = AppColors.loss;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpace.xxl),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (c.maxHeight - AppSpace.xxl * 2).clamp(
              0,
              double.infinity,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 48, color: iconColor),
              const SizedBox(height: AppSpace.lg),
              Text(title, style: AppTypography.h2, textAlign: TextAlign.center),
              const SizedBox(height: AppSpace.sm),
              Text(
                description,
                style: AppTypography.bodyMedium,
                textAlign: TextAlign.center,
              ),
              if (actionLabel != null && onActionPressed != null) ...[
                const SizedBox(height: AppSpace.xl),
                FilledButton.icon(
                  onPressed: onActionPressed,
                  icon: Icon(actionIcon, size: 18),
                  label: Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
