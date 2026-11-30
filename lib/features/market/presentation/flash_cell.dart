import 'package:material_ui/material_ui.dart';
import 'package:trading_app/features/market/domain/quote.dart';

/// Animated widget that flashes its background color briefly when a quote updates.
///
/// Flashes green (`Colors.green.withValues(alpha: 0.22)`) when price increases (`dir > 0`).
/// Flashes red (`Colors.red.withValues(alpha: 0.22)`) when price decreases (`dir < 0`).
/// Smoothly fades back to transparent over 300ms.
class FlashCell extends StatefulWidget {
  final Quote quote;
  final Widget child;

  const FlashCell({super.key, required this.quote, required this.child});

  @override
  State<FlashCell> createState() => _FlashCellState();
}

class _FlashCellState extends State<FlashCell>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Color?> _colorAnimation;
  int _lastSeq = -1;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _colorAnimation = ColorTween(
      begin: Colors.transparent,
      end: Colors.transparent,
    ).animate(_controller);
    _lastSeq = widget.quote.seq;
  }

  @override
  void didUpdateWidget(FlashCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.quote.seq != _lastSeq && widget.quote.dir != 0) {
      _lastSeq = widget.quote.seq;
      final flashColor = widget.quote.dir > 0
          ? Colors.green.withValues(alpha: 0.22)
          : Colors.red.withValues(alpha: 0.22);

      _colorAnimation = ColorTween(
        begin: flashColor,
        end: Colors.transparent,
      ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _colorAnimation,
      builder: (context, child) {
        return DecoratedBox(
          decoration: BoxDecoration(
            color: _colorAnimation.value,
            borderRadius: BorderRadius.circular(4),
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
