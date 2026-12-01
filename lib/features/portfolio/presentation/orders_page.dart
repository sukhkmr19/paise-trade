import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/l10n/user_message.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/app_empty_state.dart';
import 'package:trading_app/core/widgets/error_banner.dart';
import 'package:trading_app/core/widgets/market_widgets.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/presentation/portfolio_cubit.dart';
import 'package:trading_app/features/profile/presentation/profile_page.dart';

/// Executed orders, newest first. Lazily built, keyed rows.
class OrdersPage extends StatelessWidget {
  final VoidCallback? onOpenProfile;

  const OrdersPage({super.key, this.onOpenProfile});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.orderHistory),
        actions: [
          if (onOpenProfile != null)
            ProfileAvatarButton(onPressed: onOpenProfile!),
        ],
      ),
      body: BlocBuilder<PortfolioCubit, PortfolioState>(
        buildWhen: (prev, curr) =>
            prev.orders != curr.orders ||
            prev.hasError != curr.hasError ||
            (curr.orders.isEmpty && prev.isLoading != curr.isLoading),
        builder: (context, state) {
          final retry = context.read<PortfolioCubit>().loadPortfolio;
          if (state.isLoading && state.orders.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.orders.isEmpty && state.hasError) {
            return AppEmptyState.error(
              title: l10n.loadFailedTitle,
              description: userMessage(l10n, state.error),
              retryLabel: l10n.retry,
              onRetry: retry,
            );
          }
          if (state.orders.isEmpty) {
            return AppEmptyState(
              icon: Icons.receipt_long_outlined,
              title: l10n.noOrdersYet,
              description: l10n.emptyOrdersDescription,
            );
          }
          final orders = state.orders;
          return Column(
            children: [
              if (state.hasError)
                ErrorBanner(
                  message: userMessage(l10n, state.error),
                  actionLabel: l10n.retry,
                  onAction: retry,
                ),
              ListHeader(
                left: l10n.ordersCount(orders.length),
                right: l10n.totalValue,
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: () =>
                      context.read<PortfolioCubit>().loadPortfolio(),
                  child: ListView.separated(
                    padding: const EdgeInsets.only(bottom: AppSpace.xl),
                    itemCount: orders.length,
                    separatorBuilder: (_, _) => const Divider(
                      indent: AppSpace.gutter,
                      endIndent: AppSpace.gutter,
                    ),
                    itemBuilder: (context, i) =>
                        OrderRow(key: ValueKey(orders[i].id), order: orders[i]),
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

/// Order row: side pill + symbol, "qty x price", value, time.
class OrderRow extends StatelessWidget {
  final Order order;
  const OrderRow({super.key, required this.order});

  // Shared formatter: not re-created per row per build.
  static final DateFormat _time = DateFormat('d MMM yyyy, hh:mm a');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isBuy = order.side == OrderSide.buy;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.gutter,
        vertical: AppSpace.md,
      ),
      child: Row(
        children: [
          SidePill(isBuy: isBuy, label: isBuy ? l10n.buy : l10n.sell),
          const SizedBox(width: AppSpace.md),
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(order.symbol, style: AppTypography.h3),
                const SizedBox(height: AppSpace.xxs),
                Text(
                  '${l10n.sharesCount(order.quantity)} @ '
                  '${PaiseMoney.fromPaise(order.pricePaise).format()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.numSmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpace.md),
          compactFlexibleRight(
            context: context,
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  // Signed from the wallet's point of view: buy spends cash.
                  signedRupees(
                    isBuy ? -order.totalValuePaise : order.totalValuePaise,
                  ),
                  style: AppTypography.num,
                ),
                if (order.realizedPnlPaise case final pnl?) ...[
                  const SizedBox(height: AppSpace.xxs),
                  Text(
                    '${l10n.realizedPnl} ${signedRupees(pnl)}',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.forSign(pnl),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpace.xxs),
                Text(
                  _time.format(order.timestamp.toLocal()),
                  style: AppTypography.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
