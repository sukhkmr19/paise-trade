import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/core/l10n/app_localizations.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/app_badge.dart';
import 'package:trading_app/core/widgets/app_card.dart';
import 'package:trading_app/core/widgets/app_empty_state.dart';
import 'package:trading_app/features/portfolio/models/order_model.dart';
import 'package:trading_app/features/portfolio/presentation/portfolio_cubits.dart';

/// Chronological order execution history log page.
/// Uses common design tokens and reusable widgets ([AppCard], [AppBadge], [AppEmptyState]).
class OrdersPage extends StatelessWidget {
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.orderHistory,
          style: AppTypography.h2,
        ),
      ),
      body: BlocBuilder<PortfolioCubit, PortfolioState>(
        builder: (context, state) {
          if (state.isLoading && state.orders.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.orders.isEmpty) {
            return AppEmptyState(
              icon: Icons.receipt_long_outlined,
              title: l10n.noOrdersYet,
              description: l10n.emptyOrdersDescription,
            );
          }

          final orders = state.orders;

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final order = orders[index];
              return _OrderTile(order: order);
            },
          );
        },
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  final OrderModel order;

  const _OrderTile({required this.order});

  @override
  Widget build(BuildContext context) {
    final isBuy = order.side == OrderSide.buy;
    final sideColor = isBuy ? AppColors.gain : AppColors.loss;
    final fullName = AppConstants.stockFullNames[order.symbol] ?? order.symbol;
    final formattedDate =
        DateFormat('dd MMM yyyy, hh:mm a').format(order.timestamp);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Symbol & Reusable Side Badge vs Total Value
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  AppBadge(
                    text: order.side.name.toUpperCase(),
                    color: sideColor,
                    fontSize: 11,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    order.symbol,
                    style: AppTypography.h3,
                  ),
                ],
              ),
              Text(
                PaiseMoney.fromPaise(order.totalValuePaise).format(),
                style: AppTypography.tabular(AppTypography.h3),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Middle Row: Full Name & Quantity @ Price
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  fullName,
                  style: AppTypography.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                '${order.quantity} Shares @ ${PaiseMoney.fromPaise(order.pricePaise).format()}',
                style: AppTypography.bodyMedium.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 6),

          // Timestamp Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Executed', style: AppTypography.caption),
              Text(formattedDate, style: AppTypography.caption),
            ],
          ),
        ],
      ),
    );
  }
}
