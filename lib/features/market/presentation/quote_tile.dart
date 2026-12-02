import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:paise_trade/core/constants.dart';
import 'package:paise_trade/core/money.dart';
import 'package:paise_trade/core/theme/app_spacing.dart';
import 'package:paise_trade/core/theme/app_typography.dart';
import 'package:paise_trade/core/widgets/market_widgets.dart';
import 'package:paise_trade/core/widgets/live_value_builder.dart';
import 'package:paise_trade/features/market/domain/market_feed.dart';
import 'package:paise_trade/features/market/domain/quote.dart';
import 'package:paise_trade/features/market/presentation/flash_cell.dart';

/// Dense, live quote row: symbol + name | day range | LTP + change.
///
/// Listens only to its own symbol, so a tick rebuilds this row alone.
/// Shared by the market screen and watchlists ([showRange], [trailing]).
class QuoteTile extends StatelessWidget {
  final String symbol;
  final ValueChanged<String>? onTap;
  final bool showRange;
  final bool flash;
  final Widget? trailing;

  const QuoteTile({
    super.key,
    required this.symbol,
    this.onTap,
    this.showRange = true,
    this.flash = true,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final name = AppConstants.stockFullNames[symbol] ?? symbol;
    // Drop the range bar when space is tight (large text / narrow phone).
    final compact = isCompactMetrics(context);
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
                // Static part: built once, not on every tick.
                Expanded(
                  child: ExcludeSemantics(
                    child: Row(
                      children: [
                        if (!compact) ...[
                          StockEmblem(symbol: symbol, size: 36),
                          const SizedBox(width: AppSpace.md),
                        ],
                        Expanded(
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
                      ],
                    ),
                  ),
                ),
                // Live part: the only subtree rebuilt by a tick. Scales down
                // on narrow / large-text screens without dry-layout cost at 1x.
                compactFlexibleRight(
                  context: context,
                  child: LiveValueBuilder<Quote>(
                    valueListenable: context.read<MarketFeed>().watch(symbol),
                    builder: (context, quote) {
                      final ltpText = quote.isAvailable
                          ? PaiseMoney.fromPaise(quote.ltpPaise).format()
                          : '--';
                      return Semantics(
                        // One spoken label per row.
                        label: quote.isAvailable
                            ? context.l10n.quoteSemantics(
                                symbol,
                                name,
                                ltpText,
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
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (flash)
                                        FlashDirectionArrow(
                                          quote: quote,
                                          size: 10,
                                          padding: const EdgeInsets.only(
                                            right: AppSpace.xs,
                                          ),
                                        ),
                                      if (flash)
                                        FlashHighlight(
                                          quote: quote,
                                          child: Text(
                                            ltpText,
                                            style: AppTypography.num,
                                          ),
                                        )
                                      else
                                        Text(ltpText, style: AppTypography.num),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpace.xxs),
                                  ChangeText(
                                    changePaise: quote.changePaise,
                                    changePercent: quote.changePercent,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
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
