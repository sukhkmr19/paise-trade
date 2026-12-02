import 'package:material_ui/material_ui.dart';
import 'package:paise_trade/core/constants.dart';
import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:paise_trade/core/money.dart';
import 'package:paise_trade/core/theme/app_colors.dart';
import 'package:paise_trade/core/theme/app_spacing.dart';
import 'package:paise_trade/core/theme/app_typography.dart';
import 'package:paise_trade/core/widgets/live_value_builder.dart';
import 'package:paise_trade/core/widgets/market_widgets.dart';
import 'package:paise_trade/features/market/domain/market_feed.dart';
import 'package:paise_trade/features/market/domain/quote.dart';
import 'package:paise_trade/features/market/presentation/flash_cell.dart';

/// Sheet grabber plus Groww-inspired stock header: emblem and identity left,
/// live price with directional arrow right.
class TicketHeader extends StatelessWidget {
  final String symbol;
  final MarketFeed feed;

  const TicketHeader({super.key, required this.symbol, required this.feed});

  @override
  Widget build(BuildContext context) {
    final name = AppConstants.stockFullNames[symbol] ?? symbol;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.borderStrong,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.lg),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StockEmblem(symbol: symbol, size: 42),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          symbol,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.h2,
                        ),
                      ),
                      const SizedBox(width: AppSpace.xs + 2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceRaised,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Text('NSE', style: AppTypography.overline),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.xxs),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.md),
            compactFlexibleRight(
              context: context,
              alignment: Alignment.topRight,
              child: RepaintBoundary(
                child: LiveValueBuilder<Quote>(
                  valueListenable: feed.watch(symbol),
                  builder: (context, quote) => _LivePrice(quote: quote),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _LivePrice extends StatelessWidget {
  final Quote quote;
  const _LivePrice({required this.quote});

  @override
  Widget build(BuildContext context) {
    final ltp = quote.isAvailable
        ? PaiseMoney.fromPaise(quote.ltpPaise).format()
        : '--';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            FlashDirectionArrow(
              quote: quote,
              size: 12,
              padding: const EdgeInsets.only(right: AppSpace.xs),
            ),
            FlashHighlight(
              quote: quote,
              child: Text(
                ltp,
                style: AppTypography.num.copyWith(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.xxs),
        ChangeText(
          changePaise: quote.changePaise,
          changePercent: quote.changePercent,
        ),
      ],
    );
  }
}

/// Groww-inspired intraday Performance strip (low/high slider + prev close),
/// placed below the order summary so the form inputs stay immediately visible.
class TicketPerformanceCard extends StatelessWidget {
  final String symbol;
  final MarketFeed feed;

  const TicketPerformanceCard({
    super.key,
    required this.symbol,
    required this.feed,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return RepaintBoundary(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.sm + 2,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.performance.toUpperCase(), style: AppTypography.overline),
            const SizedBox(height: AppSpace.xs),
            Row(
              children: [
                Text(l10n.todaysLow, style: AppTypography.caption),
                const Spacer(),
                Text(l10n.todaysHigh, style: AppTypography.caption),
              ],
            ),
            const SizedBox(height: 2),
            LiveValueBuilder<Quote>(
              valueListenable: feed.watch(symbol),
              builder: (context, quote) {
                final available = quote.isAvailable;
                final lowText = available
                    ? PaiseMoney.fromPaise(quote.effectiveLow).format()
                    : '--';
                final highText = available
                    ? PaiseMoney.fromPaise(quote.effectiveHigh).format()
                    : '--';
                final prevCloseText = available
                    ? PaiseMoney.fromPaise(quote.prevClosePaise).format()
                    : '--';

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          lowText,
                          style: AppTypography.numSmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          highText,
                          style: AppTypography.numSmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    PerformanceRangeTrack(
                      lowPaise: quote.effectiveLow,
                      highPaise: quote.effectiveHigh,
                      ltpPaise: quote.ltpPaise,
                    ),
                    const Divider(height: AppSpace.sm),
                    Row(
                      children: [
                        Text(l10n.previousClose, style: AppTypography.caption),
                        const Spacer(),
                        Text(
                          prevCloseText,
                          style: AppTypography.numSmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
