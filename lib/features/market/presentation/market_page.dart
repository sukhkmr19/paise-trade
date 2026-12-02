import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paise_trade/core/constants.dart';
import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:paise_trade/core/theme/app_colors.dart';
import 'package:paise_trade/core/theme/app_spacing.dart';
import 'package:paise_trade/core/theme/app_typography.dart';
import 'package:paise_trade/core/widgets/live_value_builder.dart';
import 'package:paise_trade/core/widgets/market_widgets.dart';
import 'package:paise_trade/features/market/domain/market_feed.dart';
import 'package:paise_trade/features/market/presentation/debug_sheet.dart';
import 'package:paise_trade/features/market/presentation/quote_tile.dart';
import 'package:paise_trade/features/profile/presentation/profile_page.dart';

/// Market overview: market breadth on top, then one dense live row per stock.
class MarketPage extends StatelessWidget {
  final bool showPerformanceOverlay;
  final ValueChanged<bool>? onTogglePerformanceOverlay;
  final ValueChanged<String>? onStockSelected;
  final VoidCallback? onOpenProfile;

  const MarketPage({
    super.key,
    this.showPerformanceOverlay = false,
    this.onTogglePerformanceOverlay,
    this.onStockSelected,
    this.onOpenProfile,
  });

  void _openDebugSheet(BuildContext context) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.lg),
          ),
        ),
        builder: (_) => DebugSheet(
          showPerformanceOverlay: showPerformanceOverlay,
          onTogglePerformanceOverlay: onTogglePerformanceOverlay,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    const symbols = AppConstants.symbols;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpace.gutter,
        title: Row(
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AppColors.primary, AppColors.gain],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: const Icon(
                Icons.show_chart,
                size: 16,
                color: AppColors.onPrimary,
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Flexible(
              child: Text(l10n.appTitle, overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(width: AppSpace.sm),
            LiveDot(label: l10n.live),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: l10n.debugFeedSettings,
            onPressed: () => _openDebugSheet(context),
          ),
          if (onOpenProfile != null)
            ProfileAvatarButton(onPressed: onOpenProfile!),
          const SizedBox(width: AppSpace.xs),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: _MarketBreadth(symbols: symbols)),
          SliverToBoxAdapter(
            child: ListHeader(
              left: l10n.marketListHeader,
              right: l10n.marketListRight,
            ),
          ),
          SliverList.separated(
            itemCount: symbols.length,
            separatorBuilder: (_, _) => const Divider(
              indent: AppSpace.gutter,
              endIndent: AppSpace.gutter,
            ),
            itemBuilder: (context, i) => QuoteTile(
              key: ValueKey(symbols[i]),
              symbol: symbols[i],
              onTap: onStockSelected,
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpace.xl)),
        ],
      ),
    );
  }
}

/// Advancers vs decliners as a split bar. Listens to all symbols but is a
/// single small widget, so a tick costs one tiny repaint.
class _MarketBreadth extends StatefulWidget {
  final List<String> symbols;
  const _MarketBreadth({required this.symbols});

  @override
  State<_MarketBreadth> createState() => _MarketBreadthState();
}

class _MarketBreadthState extends State<_MarketBreadth> {
  Listenable? _merged; // created once, not per build

  @override
  Widget build(BuildContext context) {
    final symbols = widget.symbols;
    final feed = context.read<MarketFeed>();
    return RepaintBoundary(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.gutter,
          AppSpace.xs,
          AppSpace.gutter,
          AppSpace.sm,
        ),
        child: LiveListenableBuilder(
          listenable: _merged ??= Listenable.merge([
            for (final s in symbols) feed.watch(s),
          ]),
          builder: (context, _) {
            final l10n = context.l10n;
            var up = 0, down = 0;
            for (final s in symbols) {
              final c = feed.latest(s).changePaise;
              if (c > 0) up++;
              if (c < 0) down++;
            }
            final flat = symbols.length - up - down;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: AppSpace.md,
                  runSpacing: AppSpace.xxs,
                  children: [
                    Text(
                      l10n.advancingCount(up),
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.gain,
                      ),
                    ),
                    Text(
                      l10n.decliningCount(down),
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.loss,
                      ),
                    ),
                    if (flat > 0)
                      Text(
                        l10n.unchangedCount(flat),
                        style: AppTypography.bodySmall,
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.sm),
                SizedBox(
                  height: 4,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _BreadthPainter(up: up, flat: flat, down: down),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BreadthPainter extends CustomPainter {
  final int up;
  final int flat;
  final int down;

  const _BreadthPainter({
    required this.up,
    required this.flat,
    required this.down,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = up + flat + down;
    if (total <= 0 || size.width <= 0 || size.height <= 0) return;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(AppRadius.pill),
    );
    canvas.save();
    canvas.clipRRect(rrect);
    var x = 0.0;
    void drawSeg(int count, Color color) {
      if (count <= 0) return;
      final w = size.width * (count / total);
      canvas.drawRect(
        Rect.fromLTWH(x, 0, w, size.height),
        Paint()..color = color,
      );
      x += w;
    }

    drawSeg(up, AppColors.gain);
    drawSeg(flat, AppColors.borderStrong);
    drawSeg(down, AppColors.loss);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BreadthPainter old) =>
      old.up != up || old.flat != flat || old.down != down;
}
