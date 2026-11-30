import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/market_widgets.dart';
import 'package:trading_app/core/widgets/live_value_builder.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/market/presentation/flash_cell.dart';

/// Dense, live quote row: symbol + name | day range | LTP + change.
///
/// Listens only to its own symbol, so a tick rebuilds this row alone.
/// Shared by the market screen and watchlists ([showRange], [trailing]).
class QuoteTile extends StatelessWidget {
  final String symbol;
  final ValueChanged<String>? onTap;
  final bool showRange;
  final Widget? trailing;

  const QuoteTile({
    super.key,
    required this.symbol,
    this.onTap,
    this.showRange = true,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final name = AppConstants.stockFullNames[symbol] ?? symbol;
    // Drop the range bar when space is tight (large text / narrow phone).
    final compact =
        MediaQuery.textScalerOf(context).scale(10) > 13 ||
        MediaQuery.sizeOf(context).width < 360;
    return RepaintBoundary(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap == null ? null : () => onTap!(symbol),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.gutter,
              vertical: AppSpace.md,
            ),
            child: Row(
              children: [
                // Static part: built once, not on every tick (review #17).
                Expanded(
                  child: ExcludeSemantics(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(symbol, style: AppTypography.h3),
                        const SizedBox(height: AppSpace.xxs),
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption,
                        ),
                      ],
                    ),
                  ),
                ),
                // Live part: the only subtree rebuilt by a tick. Scales down
                // rather than overflowing on narrow / large-text screens.
                Flexible(
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: LiveValueBuilder<Quote>(
                        valueListenable: context.read<MarketFeed>().watch(
                          symbol,
                        ),
                        builder: (context, quote) => Semantics(
                          // One spoken label per row (review #75).
                          label: quote.isAvailable
                              ? context.l10n.quoteSemantics(
                                  symbol,
                                  name,
                                  PaiseMoney.fromPaise(quote.ltpPaise).format(),
                                  quote.changePaise >= 0
                                      ? context.l10n.up
                                      : context.l10n.down,
                                  quote.changePercent.abs().toStringAsFixed(2),
                                )
                              : context.l10n.priceUnavailableShort(symbol),
                          child: ExcludeSemantics(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (showRange && !compact) ...[
                                  const SizedBox(width: AppSpace.md),
                                  DayRangeBar(
                                    lowPaise: quote.effectiveLow,
                                    highPaise: quote.effectiveHigh,
                                    ltpPaise: quote.ltpPaise,
                                  ),
                                ],
                                const SizedBox(width: AppSpace.lg),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    FlashCell(
                                      quote: quote,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: AppSpace.xs,
                                          vertical: 1,
                                        ),
                                        child: Text(
                                          quote.isAvailable
                                              ? PaiseMoney.fromPaise(
                                                  quote.ltpPaise,
                                                ).format()
                                              : '--',
                                          style: AppTypography.num,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: AppSpace.xxs),
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        right: AppSpace.xs,
                                      ),
                                      child: ChangeText(
                                        changePaise: quote.changePaise,
                                        changePercent: quote.changePercent,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: AppSpace.sm),
                  trailing!,
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
