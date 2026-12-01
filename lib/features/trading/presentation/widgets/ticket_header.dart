import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/live_value_builder.dart';
import 'package:trading_app/core/widgets/market_widgets.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/market/presentation/flash_cell.dart';

/// Sheet grabber plus header: static identity left, live price right.
class TicketHeader extends StatelessWidget {
  final String symbol;
  final MarketFeed feed;

  const TicketHeader({super.key, required this.symbol, required this.feed});

  @override
  Widget build(BuildContext context) {
    final name = AppConstants.stockFullNames[symbol] ?? symbol;
    return Column(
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
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(symbol, style: AppTypography.h2),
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
              child: LiveValueBuilder<Quote>(
                valueListenable: feed.watch(symbol),
                builder: (context, quote) => _LivePrice(quote: quote),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        FlashCell(
          quote: quote,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
            child: Text(
              quote.isAvailable
                  ? PaiseMoney.fromPaise(quote.ltpPaise).format()
                  : '--',
              style: AppTypography.num.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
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
