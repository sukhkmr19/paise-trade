import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/live_value_builder.dart';
import 'package:trading_app/core/widgets/market_widgets.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/market/presentation/connection_status.dart';
import 'package:trading_app/features/market/presentation/debug_sheet.dart';
import 'package:trading_app/features/market/presentation/quote_tile.dart';

/// Market overview: market breadth on top, then one dense live row per stock.
class MarketPage extends StatelessWidget {
  final bool showPerformanceOverlay;
  final ValueChanged<bool>? onTogglePerformanceOverlay;
  final ValueChanged<String>? onStockSelected;

  const MarketPage({
    super.key,
    this.showPerformanceOverlay = false,
    this.onTogglePerformanceOverlay,
    this.onStockSelected,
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
    const symbols = AppConstants.availableSymbols;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppSpace.gutter,
        title: Row(
          children: [
            Flexible(
              child: Text(l10n.appTitle, overflow: TextOverflow.ellipsis),
            ),
            const SizedBox(width: AppSpace.md),
            const ConnectionIndicator(),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: l10n.debugFeedSettings,
            onPressed: () => _openDebugSheet(context),
          ),
          const SizedBox(width: AppSpace.xs),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: ReconnectingBanner()),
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
    return Padding(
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
        builder: (context) {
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
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: SizedBox(
                  height: 4,
                  width: double.infinity,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (up > 0)
                        Expanded(
                          flex: up,
                          child: const ColoredBox(color: AppColors.gain),
                        ),
                      if (flat > 0)
                        Expanded(
                          flex: flat,
                          child: const ColoredBox(
                            color: AppColors.borderStrong,
                          ),
                        ),
                      if (down > 0)
                        Expanded(
                          flex: down,
                          child: const ColoredBox(color: AppColors.loss),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
