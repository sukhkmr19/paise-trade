import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/theme/app_colors.dart';
import 'package:trading_app/core/theme/app_typography.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/market/presentation/flash_cell.dart';
import 'package:trading_app/core/widgets/live_value_builder.dart';
import 'package:trading_app/core/widgets/market_widgets.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/core/widgets/app_button.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/presentation/portfolio_cubit.dart';
import 'package:trading_app/features/trading/domain/order_validator.dart';
import 'package:trading_app/features/trading/presentation/order_confirmation_page.dart';
import 'package:trading_app/features/trading/presentation/order_error_text.dart';

/// Interactive Buy/Sell Order Ticket Modal Sheet/Page.
/// Built from design tokens and shared widgets.
class BuySellTicketPage extends StatefulWidget {
  final String symbol;
  final ScrollController? scrollController;

  const BuySellTicketPage({
    super.key,
    required this.symbol,
    this.scrollController,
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
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: BuySellTicketPage(
                symbol: symbol,
                scrollController: scrollController,
              ),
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
  final ValueNotifier<OrderSide> _sideNotifier = ValueNotifier(OrderSide.buy);
  final ValueNotifier<bool> _submittingNotifier = ValueNotifier(false);
  Listenable? _liveInputs;
  Listenable? _maxInputs;
  bool _submitted = false;

  static const _validator = OrderValidator();
  static const _quickQuantities = [1, 5, 10, 25];

  @override
  void dispose() {
    _qtyController.dispose();
    _sideNotifier.dispose();
    _submittingNotifier.dispose();
    super.dispose();
  }

  /// Executes at the LTP of the moment of submission (not the price that
  /// was on screen when the frame was built) and re-validates with it.
  Future<void> _submit(int qty, PortfolioCubit portfolioCubit) async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (context.read<MarketFeed>().connection.value != FeedConnection.live) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.waitingForPrices)));
      return;
    }
    final ltpAtSubmit = context
        .read<MarketFeed>()
        .latest(widget.symbol)
        .ltpPaise;
    final state = portfolioCubit.state;
    final held =
        state.holdings
            .where((h) => h.symbol == widget.symbol)
            .firstOrNull
            ?.quantity ??
        0;
    final side = _sideNotifier.value;

    final rejection = _validator.validate(
      side: side,
      quantity: qty,
      ltpPaise: ltpAtSubmit,
      balancePaise: state.wallet.balancePaise,
      heldQuantity: held,
    );
    if (rejection != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(rejectionText(l10n, rejection)),
          backgroundColor: AppColors.loss,
        ),
      );
      return;
    }

    // Dismiss the keyboard while saving so IME closing never collides with
    // the confirmation transition animation.
    FocusManager.instance.primaryFocus?.unfocus();
    _submittingNotifier.value = true;
    try {
      final executedOrder = await portfolioCubit.executeOrder(
        symbol: widget.symbol,
        side: side,
        quantity: qty,
        pricePaise: ltpAtSubmit,
      );
      // The sheet may have been dismissed while the order was saving: then
      // only confirm via snackbar, never pop or replace some other route.
      if (!mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.orderPlacedSnack(executedOrder.symbol))),
        );
        return;
      }
      _submitted = true;
      final receiptRoute = MaterialPageRoute<void>(
        builder: (_) => OrderConfirmationPage(
          order: executedOrder,
          updatedWalletBalancePaise: portfolioCubit.state.wallet.balancePaise,
        ),
      );
      // pushReplacement avoids running two competing route animations
      // (sheet dismiss + screen push) simultaneously on the GPU.
      if (navigator.canPop()) {
        unawaited(
          navigator.pushReplacement(receiptRoute, result: executedOrder),
        );
      } else {
        unawaited(navigator.push(receiptRoute));
      }
    } catch (e) {
      if (mounted) _submittingNotifier.value = false;
      messenger.showSnackBar(
        SnackBar(
          content: Text('${l10n.orderFailed}: ${errorText(l10n, e)}'),
          backgroundColor: AppColors.loss,
        ),
      );
    }
  }

  void _setQty(int q) {
    final text = q <= 0 ? '' : '$q';
    _qtyController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  int _parsedQty() => int.tryParse(_qtyController.text.trim()) ?? 0;

  OrderRejection? _validateFor({
    required OrderSide side,
    required int qty,
    required int ltp,
    required int cash,
    required int heldQty,
  }) {
    if (_submitted) return null;
    return _validator.validate(
      side: side,
      quantity: qty,
      ltpPaise: ltp,
      balancePaise: cash,
      heldQuantity: heldQty,
    );
  }

  String? _errorMessage({
    required AppLocalizations l10n,
    required FeedConnection connection,
    required Quote quote,
    required String raw,
    required OrderRejection? rejection,
  }) {
    if (_submitted) return null;
    if (connection != FeedConnection.live) return l10n.waitingForPrices;
    if (!quote.isAvailable) return l10n.priceUnavailable;
    if (raw.isEmpty) return l10n.invalidQuantity;
    return rejection == null ? null : rejectionText(l10n, rejection);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Rebuild only when this ticket's cash balance or held qty changes.
    final (cash, heldQty) = context.select<PortfolioCubit, (int, int)>((c) {
      final s = c.state;
      final held =
          s.holdings
              .where((h) => h.symbol == widget.symbol)
              .firstOrNull
              ?.quantity ??
          0;
      return (s.wallet.balancePaise, held);
    });
    final portfolioCubit = context.read<PortfolioCubit>();
    final feed = context.read<MarketFeed>();
    final name = AppConstants.stockFullNames[widget.symbol] ?? widget.symbol;

    _liveInputs ??= Listenable.merge([
      feed.watch(widget.symbol),
      feed.connection,
      _qtyController,
      _sideNotifier,
    ]);
    _maxInputs ??= Listenable.merge([feed.watch(widget.symbol), _sideNotifier]);
    final Listenable inputs = _liveInputs!;
    final Listenable stepperInputs = _qtyController;
    final viewPaddingBottom = MediaQuery.viewPaddingOf(context).bottom;
    final viewInsetsBottom = MediaQuery.viewInsetsOf(context).bottom;

    return RepaintBoundary(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              controller: widget.scrollController,
              padding: const EdgeInsets.fromLTRB(
                AppSpace.xl,
                AppSpace.md,
                AppSpace.xl,
                AppSpace.lg,
              ),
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
                // Header: static identity left, localized live price right.
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.symbol, style: AppTypography.h2),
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
                        valueListenable: feed.watch(widget.symbol),
                        builder: (context, quote) => Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            FlashCell(
                              quote: quote,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpace.xs,
                                ),
                                child: Text(
                                  quote.isAvailable
                                      ? PaiseMoney.fromPaise(quote.ltpPaise)
                                            .format()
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
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.xl),
                ValueListenableBuilder<OrderSide>(
                  valueListenable: _sideNotifier,
                  builder: (context, side, _) => _SideToggle(
                    isBuy: side == OrderSide.buy,
                    buyLabel: l10n.buy,
                    sellLabel: l10n.sell,
                    onChanged: (buy) => _sideNotifier.value = buy
                        ? OrderSide.buy
                        : OrderSide.sell,
                  ),
                ),
                const SizedBox(height: AppSpace.xl),
                Text(
                  l10n.quantity.toUpperCase(),
                  style: AppTypography.overline,
                ),
                const SizedBox(height: AppSpace.sm),
                // Stepper & input: TextField stays outside price-tick rebuilds.
                Row(
                  children: [
                    LiveListenableBuilder(
                      listenable: stepperInputs,
                      builder: (context, _) {
                        final qty = _parsedQty();
                        return _StepButton(
                          icon: Icons.remove,
                          tooltip: l10n.decreaseQty,
                          onPressed: qty > 1 ? () => _setQty(qty - 1) : null,
                        );
                      },
                    ),
                    const SizedBox(width: AppSpace.sm),
                    Expanded(
                      child: LiveListenableBuilder(
                        listenable: inputs,
                        child: TextField(
                          controller: _qtyController,
                          textAlign: TextAlign.center,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(7),
                          ],
                          style: AppTypography.num.copyWith(fontSize: 20),
                          decoration: const InputDecoration(
                            hintText: '0',
                            isDense: true,
                          ),
                        ),
                        builder: (context, child) {
                          final raw = _qtyController.text.trim();
                          final quote = feed.latest(widget.symbol);
                          final rejection = _validateFor(
                            side: _sideNotifier.value,
                            qty: _parsedQty(),
                            ltp: quote.ltpPaise,
                            cash: cash,
                            heldQty: heldQty,
                          );
                          final hasQtyInputError =
                              raw.isNotEmpty && rejection != null;
                          if (!hasQtyInputError) return child!;
                          return Theme(
                            data: Theme.of(context).copyWith(
                              inputDecorationTheme: Theme.of(context)
                                  .inputDecorationTheme
                                  .copyWith(
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.md,
                                      ),
                                      borderSide: const BorderSide(
                                        color: AppColors.loss,
                                      ),
                                    ),
                                  ),
                            ),
                            child: child!,
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpace.sm),
                    _StepButton(
                      icon: Icons.add,
                      tooltip: l10n.increaseQty,
                      onPressed: () => _setQty(_parsedQty() + 1),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.md),
                Wrap(
                  spacing: AppSpace.sm,
                  children: [
                    for (final q in _quickQuantities)
                      ActionChip(
                        label: Text('$q'),
                        onPressed: () => _setQty(q),
                      ),
                    LiveListenableBuilder(
                      listenable: _maxInputs!,
                      builder: (context, _) {
                        final ltp = feed.latest(widget.symbol).ltpPaise;
                        final isBuy = _sideNotifier.value == OrderSide.buy;
                        final maxQty =
                            (isBuy ? (ltp == 0 ? 0 : cash ~/ ltp) : heldQty)
                                .clamp(0, Order.maxQuantity);
                        return ActionChip(
                          label: Text(l10n.maxQty(maxQty)),
                          onPressed: maxQty > 0 ? () => _setQty(maxQty) : null,
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: AppSpace.lg),
                // Live summary, error banner & order value: only subtree that
                // depends on price ticks, side toggle, or typed quantity.
                RepaintBoundary(
                  child: LiveListenableBuilder(
                    listenable: inputs,
                    builder: (context, _) {
                      final side = _sideNotifier.value;
                      final isBuy = side == OrderSide.buy;
                      final quote = feed.latest(widget.symbol);
                      final ltp = quote.ltpPaise;
                      final raw = _qtyController.text.trim();
                      final qty = int.tryParse(raw) ?? 0;
                      final orderValue = qty * ltp;
                      final rejection = _validateFor(
                        side: side,
                        qty: qty,
                        ltp: ltp,
                        cash: cash,
                        heldQty: heldQty,
                      );
                      final error = _errorMessage(
                        l10n: l10n,
                        connection: feed.connection.value,
                        quote: quote,
                        raw: raw,
                        rejection: rejection,
                      );
                      final cashAfter = isBuy
                          ? cash - orderValue
                          : cash + orderValue;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (error != null) ...[
                            _ErrorBanner(text: error),
                            const SizedBox(height: AppSpace.md),
                          ],
                          _InfoRow(
                            label: l10n.marketPrice,
                            value: quote.isAvailable
                                ? PaiseMoney.fromPaise(ltp).format()
                                : '--',
                          ),
                          _InfoRow(
                            label: isBuy
                                ? l10n.availableBalance
                                : l10n.heldQuantity,
                            value: isBuy
                                ? PaiseMoney.fromPaise(cash).format()
                                : '$heldQty',
                          ),
                          _InfoRow(
                            label: l10n.cashAfterOrder,
                            value: error != null
                                ? '—'
                                : PaiseMoney.fromPaise(cashAfter).format(),
                            muted: error != null,
                          ),
                          const Divider(height: AppSpace.xl),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.estimatedOrderValue,
                                  style: AppTypography.bodyMedium.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpace.md),
                              compactFlexibleRight(
                                context: context,
                                child: Text(
                                  PaiseMoney.fromPaise(orderValue).format(),
                                  style: AppTypography.display.copyWith(
                                    fontSize: 24,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          // Pinned action area lifts cleanly above the soft keyboard.
          Container(
            padding: EdgeInsets.fromLTRB(
              AppSpace.xl,
              AppSpace.md,
              AppSpace.xl,
              AppSpace.md + math.max(viewPaddingBottom, viewInsetsBottom),
            ),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Column(
              children: [
                ValueListenableBuilder<bool>(
                  valueListenable: _submittingNotifier,
                  builder: (context, isSubmitting, _) => LiveListenableBuilder(
                    listenable: inputs,
                    builder: (context, _) {
                      final side = _sideNotifier.value;
                      final isBuy = side == OrderSide.buy;
                      final sideColor = isBuy ? AppColors.gain : AppColors.loss;
                      final quote = feed.latest(widget.symbol);
                      final ltp = quote.ltpPaise;
                      final raw = _qtyController.text.trim();
                      final qty = int.tryParse(raw) ?? 0;
                      final rejection = _validateFor(
                        side: side,
                        qty: qty,
                        ltp: ltp,
                        cash: cash,
                        heldQty: heldQty,
                      );
                      final error = _errorMessage(
                        l10n: l10n,
                        connection: feed.connection.value,
                        quote: quote,
                        raw: raw,
                        rejection: rejection,
                      );
                      return AppButton(
                        label: isBuy
                            ? l10n.confirmBuyOrder
                            : l10n.confirmSellOrder,
                        backgroundColor: sideColor,
                        textColor: AppColors.background,
                        isLoading: isSubmitting,
                        onPressed: error == null && !isSubmitting
                            ? () => _submit(qty, portfolioCubit)
                            : null,
                      );
                    },
                  ),
                ),
                const SizedBox(height: AppSpace.sm),
                Text(l10n.marketOrderNote, style: AppTypography.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Two-segment Buy / Sell control. Selected side gets its direction colour;
/// the label also changes weight, so it does not rely on colour alone.
class _SideToggle extends StatelessWidget {
  final bool isBuy;
  final String buyLabel;
  final String sellLabel;
  final ValueChanged<bool> onChanged;

  const _SideToggle({
    required this.isBuy,
    required this.buyLabel,
    required this.sellLabel,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    Widget seg(String label, bool buy) {
      final selected = isBuy == buy;
      final color = buy ? AppColors.gain : AppColors.loss;
      return Expanded(
        child: Semantics(
          selected: selected,
          button: true,
          child: GestureDetector(
            onTap: () => onChanged(buy),
            child: Container(
              constraints: const BoxConstraints(minHeight: 44),
              padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? color : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.md - 2),
              ),
              child: Text(
                label,
                style: AppTypography.h3.copyWith(
                  color: selected
                      ? AppColors.background
                      : AppColors.textSecondary,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  letterSpacing: 1,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surfaceRaised,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(children: [seg(buyLabel, true), seg(sellLabel, false)]),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton.outlined(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      style: IconButton.styleFrom(
        fixedSize: const Size(48, 48),
        side: const BorderSide(color: AppColors.borderStrong),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool muted;
  const _InfoRow({
    required this.label,
    required this.value,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs + 1),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTypography.bodySmall)),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTypography.numSmall.copyWith(
                color: muted ? AppColors.textMuted : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String text;
  const _ErrorBanner({required this.text});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpace.md),
        decoration: BoxDecoration(
          color: AppColors.lossSubtle,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.loss.withValues(alpha: 0.5)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline, size: 18, color: AppColors.loss),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Text(
                text,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
