import 'package:material_ui/material_ui.dart';
import 'package:paise_trade/core/theme/app_colors.dart';
import 'package:paise_trade/core/theme/app_spacing.dart';
import 'package:paise_trade/core/widgets/market_widgets.dart';
import 'package:paise_trade/features/market/domain/quote.dart';

/// Briefly tints the directional tick indicator on a price tick: gain colour
/// when the price rose, loss colour when it fell, smoothly easing back to
/// [baseColor] over [AppMotion.flash] with no background box.
///
/// Tracks the most recent non-zero tick direction ([currentDir]) so an explicit
/// up/down arrow remains clear without rapidly strobing numeric price digits.
/// Allocation-free per tick: one controller and one curve are created in
/// [initState]; a tick only swaps the start colour and restarts the
/// controller. Honors the OS "reduce motion" setting (no flash).
class FlashCell extends StatefulWidget {
  final Quote quote;
  final Color baseColor;
  final Widget? child;
  final Widget Function(BuildContext context, Color textColor, int dir)?
  builder;

  const FlashCell({
    super.key,
    required this.quote,
    this.baseColor = AppColors.textMuted,
    this.child,
    this.builder,
  }) : assert(
         (child != null) ^ (builder != null),
         'Provide either child or builder, not both.',
       );

  @override
  State<FlashCell> createState() => FlashCellState();
}

@visibleForTesting
class FlashCellState extends State<FlashCell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curve;
  late Color _from = widget.baseColor;
  int _lastSeq = -1;
  int _lastDir = 0;

  /// Current flash colour (exposed for tests).
  Color get currentColor =>
      Color.lerp(_from, widget.baseColor, _curve.value) ?? widget.baseColor;

  /// Latest non-zero tick direction, falling back to day change direction.
  int get currentDir =>
      _lastDir != 0 ? _lastDir : widget.quote.changePaise.sign;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotion.flash,
      value: 1, // start at baseColor
    );
    _curve = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _lastSeq = widget.quote.seq;
    _lastDir = widget.quote.dir;
  }

  @override
  void didUpdateWidget(FlashCell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final q = widget.quote;
    if (q.seq == _lastSeq) return;
    _lastSeq = q.seq;
    if (q.dir == 0) {
      if (q.seq == 0) {
        _lastDir = 0;
        _controller.value = 1;
      }
      return;
    }
    _lastDir = q.dir;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return;
    _from = q.dir > 0 ? AppColors.gain : AppColors.loss;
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
    // Own RepaintBoundary isolates the fade animation to just the tick arrow
    // slot so sibling static labels and CustomPaint in QuoteTile never repaint.
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _curve,
        builder: (context, child) {
          final color = currentColor;
          if (widget.builder != null) {
            return widget.builder!(context, color, currentDir);
          }
          return DefaultTextStyle.merge(
            style: TextStyle(color: color),
            child: child!,
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// Shared animated directional tick indicator rendered via [DirectionArrow.vector]
/// so 90 Hz colour fades never re-layout text glyphs or mark semantics dirty.
class FlashDirectionArrow extends StatelessWidget {
  final Quote quote;
  final double size;
  final EdgeInsetsGeometry padding;

  const FlashDirectionArrow({
    super.key,
    required this.quote,
    required this.size,
    required this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return FlashCell(
      quote: quote,
      builder: (_, color, dir) => dir == 0
          ? const SizedBox.shrink()
          : Padding(
              padding: padding,
              child: DirectionArrow.vector(
                direction: dir,
                color: color,
                size: size,
              ),
            ),
    );
  }
}

/// Briefly tints the background behind a price on every tick: green when it
/// rose, red when it fell, fading out over [AppMotion.flash].
class FlashHighlight extends StatelessWidget {
  final Quote quote;
  final Widget child;

  const FlashHighlight({super.key, required this.quote, required this.child});

  @override
  Widget build(BuildContext context) {
    return FlashCell(
      quote: quote,
      baseColor: const Color(0x00000000),
      builder: (_, color, _) => DecoratedBox(
        decoration: BoxDecoration(
          color: color.withValues(alpha: color.a * 0.2),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: child,
        ),
      ),
    );
  }
}
