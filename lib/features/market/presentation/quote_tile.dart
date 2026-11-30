import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/market_widgets.dart';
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
            child: ValueListenableBuilder<Quote>(
              valueListenable: context.read<MarketFeed>().watch(symbol),
              builder: (context, quote, _) {
                return Row(
                  children: [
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
                    if (showRange) ...[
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
                        // Only the LTP flashes; colour stays neutral so the
                        // flash (and the change below) carry direction.
                        FlashCell(
                          quote: quote,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpace.xs,
                              vertical: 1,
                            ),
                            child: Text(
                              quote.isAvailable
                                  ? PaiseMoney.fromPaise(quote.ltpPaise)
                                        .format()
                                  : '--',
                              style: AppTypography.num,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpace.xxs),
                        Padding(
                          padding: const EdgeInsets.only(right: AppSpace.xs),
                          child: ChangeText(
                            changePaise: quote.changePaise,
                            changePercent: quote.changePercent,
                          ),
                        ),
                      ],
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: AppSpace.sm),
                      trailing!,
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
