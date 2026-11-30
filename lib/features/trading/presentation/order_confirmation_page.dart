import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/app_badge.dart';
import 'package:trading_app/core/widgets/app_button.dart';
import 'package:trading_app/core/widgets/app_card.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';

/// Screen displaying the order execution receipt confirmation.
/// Uses common design tokens and reusable widgets ([AppCard], [AppBadge], [AppButton]).
class OrderConfirmationPage extends StatelessWidget {
  final Order order;
  final int updatedWalletBalancePaise;

  const OrderConfirmationPage({
    super.key,
    required this.order,
    required this.updatedWalletBalancePaise,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isBuy = order.side == OrderSide.buy;
    final themeColor = isBuy ? AppColors.gain : AppColors.loss;
    final fullName = AppConstants.stockFullNames[order.symbol] ?? order.symbol;
    final formattedDate = DateFormat('dd MMM yyyy, hh:mm:ss a')
        .format(order.timestamp);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.orderReceipt, style: AppTypography.h2),
        automaticallyImplyLeading: false,
      ),
      // Scrollable so the receipt never overflows on small or landscape
      // screens; spacers still centre it when there is room.
      body: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: (constraints.maxHeight - 48).clamp(0, double.infinity),
            ),
            child: IntrinsicHeight(
              child: Column(
                children: [
                  const Spacer(),

                  // Success Icon Check
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: themeColor.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.check_circle_outline,
                      size: 80,
                      color: themeColor,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Execution Title
                  Text(
                    l10n.orderExecutedSuccessfully,
                    style: AppTypography.h1,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),

                  // Side Badge & Symbol
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AppBadge(
                        text: order.side.name.toUpperCase(),
                        color: themeColor,
                        fontSize: 12,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${order.quantity} Shares of ${order.symbol}',
                        style: AppTypography.h2,
                      ),
                    ],
                  ),
                  Text(fullName, style: AppTypography.bodySmall),
                  const SizedBox(height: 32),

                  // Reusable AppCard for Receipt
                  AppCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        _buildReceiptRow(
                          l10n.executedLtp,
                          PaiseMoney.fromPaise(order.pricePaise).format(),
                        ),
                        const Divider(height: 24, color: AppColors.border),
                        _buildReceiptRow(
                          l10n.totalValue,
                          PaiseMoney.fromPaise(order.totalValuePaise).format(),
                          isBold: true,
                        ),
                        const Divider(height: 24, color: AppColors.border),
                        _buildReceiptRow(
                          l10n.updatedWalletBalance,
                          PaiseMoney.fromPaise(updatedWalletBalancePaise)
                              .format(),
                        ),
                        const Divider(height: 24, color: AppColors.border),
                        _buildReceiptRow(
                          l10n.timestamp,
                          formattedDate,
                          isSmall: true,
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // Reusable AppButton
                  AppButton(
                    label: l10n.done,
                    backgroundColor: themeColor,
                    onPressed: () {
                      Navigator.of(context).pop();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReceiptRow(
    String label,
    String value, {
    bool isBold = false,
    bool isSmall = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: isSmall ? AppTypography.caption : AppTypography.bodyMedium,
        ),
        Text(
          value,
          style: AppTypography.tabular(
            isSmall
                ? AppTypography.caption
                : (isBold ? AppTypography.h3 : AppTypography.bodyLarge),
          ),
        ),
      ],
    );
  }
}
