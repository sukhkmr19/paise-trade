import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/app_card.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/market/presentation/flash_cell.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Represents a stock row tile in the Market Overview screen.
/// Uses common design tokens and [AppCard] for consistent styling.
class QuoteTile extends StatelessWidget {
  final String symbol;
  final ValueChanged<String>? onTap;

  const QuoteTile({super.key, required this.symbol, this.onTap});

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ValueListenableBuilder<Quote>(
        valueListenable: context.read<MarketFeed>().watch(symbol),
        builder: (context, quote, child) {
          final isPositive = quote.changePaise > 0;
          final isNegative = quote.changePaise < 0;
          final signText = isPositive ? '+' : (isNegative ? '-' : '');

          final changeColor = isPositive
              ? AppColors.gain
              : (isNegative ? AppColors.loss : AppColors.textSecondary);

          final fullName =
              AppConstants.stockFullNames[quote.symbol] ?? quote.symbol;

          return AppCard(
            margin: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
            padding: EdgeInsets.zero,
            onTap: () {
              if (onTap != null) {
                onTap!(symbol);
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 12.0,
              ),
              child: Row(
                children: [
                  // Stock Symbol, Full Name, High/Low
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(quote.symbol, style: AppTypography.h3),
                        const SizedBox(height: 2),
                        Text(
                          fullName,
                          style: AppTypography.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Text(
                              'H: ${PaiseMoney.fromPaise(quote.effectiveHigh).format()}',
                              style: AppTypography.tabular(
                                AppTypography.caption,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              'L: ${PaiseMoney.fromPaise(quote.effectiveLow).format()}',
                              style: AppTypography.tabular(
                                AppTypography.caption,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Live LTP & Change %
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Only the LTP cell flashes, not the whole row.
                      FlashCell(
                        quote: quote,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          child: Text(
                            PaiseMoney.fromPaise(quote.ltpPaise).format(),
                            style: AppTypography.tabular(
                              AppTypography.h3.copyWith(color: changeColor),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isPositive
                                ? Icons.arrow_drop_up
                                : (isNegative
                                      ? Icons.arrow_drop_down
                                      : Icons.remove),
                            color: changeColor,
                            size: 16,
                          ),
                          Text(
                            '$signText${PaiseMoney.fromPaise(quote.changePaise.abs()).format()} (${quote.changePercent.abs().toStringAsFixed(2)}%)',
                            style: AppTypography.tabular(
                              AppTypography.bodySmall.copyWith(
                                color: changeColor,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
