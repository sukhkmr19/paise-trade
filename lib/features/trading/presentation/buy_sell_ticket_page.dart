import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/core/widgets/app_button.dart';
import 'package:trading_app/core/widgets/app_text_field.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/presentation/portfolio_cubit.dart';
import 'package:trading_app/features/trading/presentation/order_confirmation_page.dart';

/// Interactive Buy/Sell Order Ticket Modal Sheet/Page.
/// Uses common components ([AppButton], [AppTextField]) and design tokens.
class BuySellTicketPage extends StatefulWidget {
  final String symbol;

  const BuySellTicketPage({
    super.key,
    required this.symbol,
  });

  /// Displays the ticket as a Draggable Scrollable Modal Bottom Sheet.
  static Future<Order?> showAsModalSheet(
    BuildContext context, {
    required String symbol,
  }) {
    return showModalBottomSheet<Order>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return DraggableScrollableSheet(
          initialChildSize: 0.85,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (_, scrollController) {
            return Container(
              decoration: BoxDecoration(
                color: Theme.of(sheetContext).scaffoldBackgroundColor,
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: BuySellTicketPage(symbol: symbol),
            );
          },
        );
      },
    );
  }

  @override
  State<BuySellTicketPage> createState() => _BuySellTicketPageState();
}

class _BuySellTicketPageState extends State<BuySellTicketPage> {
  final TextEditingController _qtyController = TextEditingController(text: '1');
  OrderSide _selectedSide = OrderSide.buy;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final portfolioCubit = context.watch<PortfolioCubit>();
    final portfolioState = portfolioCubit.state;

    final availableWalletPaise = portfolioState.wallet.balancePaise;
    final fullName =
        AppConstants.stockFullNames[widget.symbol] ?? widget.symbol;

    final isBuy = _selectedSide == OrderSide.buy;
    final themeColor = isBuy ? AppColors.gain : AppColors.loss;

    // Get held quantity for this stock
    final holding = portfolioState.holdings
        .where((h) => h.symbol == widget.symbol)
        .firstOrNull;
    final heldQty = holding?.quantity ?? 0;

    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        top: 12,
        left: 20,
        right: 20,
      ),
      child: ValueListenableBuilder<Quote>(
        valueListenable: context.read<MarketFeed>().watch(widget.symbol),
        builder: (context, quote, _) {
          final liveLtp = quote.ltpPaise;
          final qty = int.tryParse(_qtyController.text.trim()) ?? 0;
          final orderValuePaise = qty * liveLtp;

          // Inline Validations
          String? inlineError;
          if (_qtyController.text.trim().isEmpty || qty <= 0) {
            inlineError = l10n.invalidQuantity;
          } else if (isBuy && orderValuePaise > availableWalletPaise) {
            inlineError =
                '${l10n.insufficientBalance} (${l10n.availableBalance}: ${PaiseMoney.fromPaise(availableWalletPaise).format()})';
          } else if (!isBuy && qty > heldQty) {
            inlineError =
                '${l10n.insufficientHolding} ($heldQty shares available)';
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Stock Symbol Header & Live Price
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.symbol,
                        style: AppTypography.h1,
                      ),
                      Text(
                        fullName,
                        style: AppTypography.bodySmall,
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        PaiseMoney.fromPaise(liveLtp).format(),
                        style: AppTypography.tabular(
                          AppTypography.h1.copyWith(color: themeColor),
                        ),
                      ),
                      Text(
                        '${quote.changePaise >= 0 ? '+' : ''}${PaiseMoney.fromPaise(quote.changePaise).format()} (${quote.changePercent.toStringAsFixed(2)}%)',
                        style: AppTypography.tabular(
                          AppTypography.bodySmall.copyWith(
                            color: quote.changePaise >= 0
                                ? AppColors.gain
                                : AppColors.loss,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const Divider(height: 24, color: AppColors.border),

              // Side Toggle: BUY / SELL Segmented Button
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            isBuy ? AppColors.gain : AppColors.cardSurface,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        setState(() {
                          _selectedSide = OrderSide.buy;
                        });
                      },
                      child: Text(
                        l10n.buy,
                        style: AppTypography.h3,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            !isBuy ? AppColors.loss : AppColors.cardSurface,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        setState(() {
                          _selectedSide = OrderSide.sell;
                        });
                      },
                      child: Text(
                        l10n.sell,
                        style: AppTypography.h3,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Buying Power / Holding Qty Banner
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isBuy ? l10n.availableBalance : 'Shares Held',
                      style: AppTypography.bodySmall,
                    ),
                    Text(
                      isBuy
                          ? PaiseMoney.fromPaise(availableWalletPaise).format()
                          : '$heldQty Shares',
                      style: AppTypography.h3,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Reusable Quantity AppTextField
              AppTextField(
                controller: _qtyController,
                labelText: l10n.quantityShares,
                hintText: 'Enter quantity',
                errorText: inlineError,
                suffixText: 'shares',
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) {
                  setState(() {});
                },
              ),
              const SizedBox(height: 20),

              // Order Value Summary Row
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: themeColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n.estimatedOrderValue,
                      style: AppTypography.h3,
                    ),
                    Text(
                      PaiseMoney.fromPaise(orderValuePaise).format(),
                      style: AppTypography.tabular(
                        AppTypography.h2.copyWith(color: themeColor),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Reusable AppButton with double-tap guard
              AppButton(
                label: isBuy ? l10n.confirmBuyOrder : l10n.confirmSellOrder,
                backgroundColor: themeColor,
                isLoading: _isSubmitting,
                onPressed: inlineError == null
                    ? () async {
                        setState(() {
                          _isSubmitting = true;
                        });

                        try {
                          final executedOrder =
                              await portfolioCubit.executeOrder(
                            symbol: widget.symbol,
                            side: _selectedSide,
                            quantity: qty,
                            pricePaise: liveLtp,
                          );

                          if (!context.mounted) return;
                          if (Navigator.of(context).canPop()) {
                            Navigator.of(context).pop(executedOrder);
                          }

                          // Navigate to Order Confirmation Page
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => OrderConfirmationPage(
                                order: executedOrder,
                                updatedWalletBalancePaise:
                                    portfolioCubit.state.wallet.balancePaise,
                              ),
                            ),
                          );
                        } catch (e) {
                          if (!context.mounted) return;
                          setState(() {
                            _isSubmitting = false;
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${l10n.orderFailed}: ${e.toString()}'),
                              backgroundColor: AppColors.loss,
                            ),
                          );
                        }
                      }
                    : null,
              ),
              const SizedBox(height: 10),
            ],
          );
        },
      ),
    );
  }
}
