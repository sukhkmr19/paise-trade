import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/theme/app_colors.dart';

/// Common Reusable Container Card Component for **ApexTrader**.
///
/// Provides consistent elevation, rounded borders, background colors, and optional
/// interactive tap callbacks across stock tiles, portfolio cards, and order list items.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final double borderRadius;

  const AppCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.onTap,
    this.backgroundColor,
    this.borderRadius = 12.0,
  });

  @override
  Widget build(BuildContext context) {
    final cardContent = Container(
      padding: padding ?? const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.cardSurface,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: child,
    );

    if (onTap == null) {
      return Container(
        margin: margin ?? const EdgeInsets.only(bottom: 10.0),
        child: cardContent,
      );
    }

    return Container(
      margin: margin ?? const EdgeInsets.only(bottom: 10.0),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(borderRadius),
          onTap: onTap,
          child: cardContent,
        ),
      ),
    );
  }
}
