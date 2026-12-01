import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/features/market/domain/quote.dart';

/// Briefly tints its background on a price tick: gain colour when the price
/// rose, loss colour when it fell, fading out over [AppMotion.flash].
///
/// Allocation-free per tick: one controller and one curve are created in
/// [initState]; a tick only swaps the start colour and restarts the
/// controller. Honors the OS "reduce motion" setting (no flash).
class FlashCell extends StatefulWidget {
  final Quote quote;
  final Widget child;

  const FlashCell({super.key, required this.quote, required this.child});

  @override
  State<FlashCell> createState() => FlashCellState();
}

@visibleForTesting
class FlashCellState extends State<FlashCell>
    with SingleTickerProviderStateMixin {
  static const _radius = BorderRadius.all(Radius.circular(AppRadius.sm));

  late final AnimationController _controller;
  late final CurvedAnimation _curve;
  Color _from = Colors.transparent;
  int _lastSeq = -1;

  /// Current tint (exposed for tests).
  Color get currentColor =>
      Color.lerp(_from, Colors.transparent, _curve.value) ?? Colors.transparent;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.flash,
      value: 1, // start "faded out"
    );
    _curve = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _lastSeq = widget.quote.seq;
  }

  @override
  void didUpdateWidget(FlashCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final q = widget.quote;
    if (q.seq == _lastSeq || q.dir == 0) return;
    _lastSeq = q.seq;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _from = (q.dir > 0 ? AppColors.gain : AppColors.loss).withValues(
      alpha: 0.28,
    );
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Own RepaintBoundary isolates the 260ms fade animation to just the price
    // pill so sibling static text and CustomPaint in QuoteTile never repaint.
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _curve,
        builder: (context, child) {
          final color = currentColor;
          if (color.a == 0) return child!;
          return DecoratedBox(
            decoration: BoxDecoration(color: color, borderRadius: _radius),
            child: child,
          );
        },
        child: widget.child,
      ),
    );
  }
}
