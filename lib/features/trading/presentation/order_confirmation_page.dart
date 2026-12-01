import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/app_button.dart';
import 'package:trading_app/core/widgets/market_widgets.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';

/// Order receipt. Plain scrollable layout (no IntrinsicHeight),
/// pinned "Done" in a safe area.
class OrderConfirmationPage extends StatelessWidget {
  final Order order;
  final int updatedWalletBalancePaise;

  const OrderConfirmationPage({
    super.key,
    required this.order,
    required this.updatedWalletBalancePaise,
  });

  static final DateFormat _time = DateFormat('d MMM yyyy, hh:mm:ss a');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isBuy = order.side == OrderSide.buy;
    final color = isBuy ? AppColors.gain : AppColors.loss;
    final name = AppConstants.stockFullNames[order.symbol] ?? order.symbol;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.orderReceipt),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppSpace.xl),
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: isBuy
                              ? AppColors.gainSubtle
                              : AppColors.lossSubtle,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check,
                          color: color,
                          semanticLabel: l10n.orderExecutedSuccessfully,
                        ),
                      ),
                      const SizedBox(width: AppSpace.md),
                      Expanded(
                        child: Text(
                          l10n.orderExecutedSuccessfully,
                          style: AppTypography.h2,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.xl),
                  Row(
                    children: [
                      SidePill(
                        isBuy: isBuy,
                        label: isBuy ? l10n.buy : l10n.sell,
                      ),
                      const SizedBox(width: AppSpace.sm),
                      Expanded(
                        child: Text(
                          '${l10n.sharesCount(order.quantity)} · ${order.symbol}',
                          style: AppTypography.h3,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpace.xxs),
                  Text(name, style: AppTypography.bodySmall),
                  const SizedBox(height: AppSpace.xl),
                  Text(
                    l10n.totalValue.toUpperCase(),
                    style: AppTypography.overline,
                  ),
                  const SizedBox(height: AppSpace.xs),
                  ScaleDownIfTight(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      PaiseMoney.fromPaise(order.totalValuePaise).format(),
                      style: AppTypography.display,
                    ),
                  ),
                  const SizedBox(height: AppSpace.xl),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.lg,
                      vertical: AppSpace.xs,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(AppRadius.lg),
                      border: Border.all(color: AppColors.borderStrong),
                    ),
                    child: Column(
                      children: [
                        _Row(
                          l10n.executedLtp,
                          PaiseMoney.fromPaise(order.pricePaise).format(),
                        ),
                        const Divider(),
                        _Row(
                          l10n.updatedWalletBalance,
                          PaiseMoney.fromPaise(updatedWalletBalancePaise)
                              .format(),
                        ),
                        const Divider(),
                        _Row(
                          l10n.timestamp,
                          _time.format(order.timestamp.toLocal()),
                        ),
                        const Divider(),
                        _Row(l10n.orderId, order.id),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.xl,
                AppSpace.sm,
                AppSpace.xl,
                AppSpace.lg,
              ),
              child: AppButton(
                label: l10n.done,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  const _Row(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: Text(label, style: AppTypography.bodySmall)),
          const SizedBox(width: AppSpace.lg),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTypography.numSmall.copyWith(
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
