import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/core/theme/app_spacing.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/presentation/portfolio_cubit.dart';
import 'package:trading_app/features/trading/presentation/order_confirmation_page.dart';
import 'package:trading_app/features/trading/presentation/ticket_cubit.dart';
import 'package:trading_app/features/trading/presentation/widgets/confirm_bar.dart';
import 'package:trading_app/features/trading/presentation/widgets/quantity_stepper.dart';
import 'package:trading_app/features/trading/presentation/widgets/side_toggle.dart';
import 'package:trading_app/features/trading/presentation/widgets/ticket_snack.dart';
import 'package:trading_app/features/trading/presentation/widgets/ticket_header.dart';
import 'package:trading_app/features/trading/presentation/widgets/ticket_info_rows.dart';

/// Interactive Buy/Sell order ticket. Renders [TicketCubit] state and
/// dispatches intents; navigation and snackbars react to emitted outcomes.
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
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, scrollController) => Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: Theme.of(sheetContext).scaffoldBackgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: BuySellTicketPage(
            symbol: symbol,
            scrollController: scrollController,
          ),
        ),
      ),
    );
  }

  @override
  State<BuySellTicketPage> createState() => _BuySellTicketPageState();
}

class _BuySellTicketPageState extends State<BuySellTicketPage> {
  late final TicketCubit _cubit = TicketCubit(
    symbol: widget.symbol,
    feed: context.read<MarketFeed>(),
    portfolio: context.read<PortfolioCubit>(),
  );
  late final TextEditingController _qty = TextEditingController(
    text: _cubit.state.qtyText,
  )..addListener(() => _cubit.quantityChanged(_qty.text));
  ScaffoldMessengerState? _messenger;
  AppLocalizations? _l10n;
  Future<TicketOutcome?>? _inFlight;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _messenger = ScaffoldMessenger.maybeOf(context);
    _l10n = context.l10n;
  }

  @override
  void dispose() {
    // The sheet may be dismissed while the order is saving: then only
    // confirm via snackbar, never pop or replace some other route.
    final pending = _inFlight;
    final messenger = _messenger;
    final l10n = _l10n!;
    final s = _cubit.state;
    if (pending != null &&
        s.phase == TicketPhase.submitting &&
        messenger != null) {
      unawaited(
        pending.then((o) {
          if (o != null) showTicketSnack(messenger, l10n, o);
        }),
      );
    }
    _qty.dispose();
    unawaited(_cubit.close());
    super.dispose();
  }

  void _submit() => _inFlight = _cubit.submit();

  void _onOutcome(BuildContext context, TicketState state) {
    final outcome = state.outcome;
    if (outcome is! OrderPlaced) {
      if (outcome != null) showTicketSnack(_messenger!, context.l10n, outcome);
      return;
    }
    final navigator = Navigator.of(context);
    final receiptRoute = MaterialPageRoute<void>(
      builder: (_) => OrderConfirmationPage(
        order: outcome.order,
        updatedWalletBalancePaise: outcome.walletBalancePaise,
      ),
    );
    // pushReplacement avoids running two competing route animations
    // (sheet dismiss + screen push) simultaneously on the GPU.
    if (navigator.canPop()) {
      unawaited(navigator.pushReplacement(receiptRoute, result: outcome.order));
    } else {
      unawaited(navigator.push(receiptRoute));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BlocProvider.value(
      value: _cubit,
      child: MultiBlocListener(
        listeners: [
          BlocListener<TicketCubit, TicketState>(
            listenWhen: (_, s) => s.outcome != null,
            listener: _onOutcome,
          ),
          // Dismiss the keyboard while saving so IME closing never collides
          // with the confirmation transition animation.
          BlocListener<TicketCubit, TicketState>(
            listenWhen: (p, s) => !p.isSubmitting && s.isSubmitting,
            listener: (_, _) => FocusManager.instance.primaryFocus?.unfocus(),
          ),
          BlocListener<TicketCubit, TicketState>(
            listenWhen: (_, s) => s.qtyText != _qty.text,
            listener: (_, s) => _qty.value = TextEditingValue(
              text: s.qtyText,
              selection: TextSelection.collapsed(offset: s.qtyText.length),
            ),
          ),
        ],
        child: RepaintBoundary(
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
                    TicketHeader(symbol: widget.symbol, feed: _cubit.feed),
                    const SizedBox(height: AppSpace.xl),
                    BlocSelector<TicketCubit, TicketState, bool>(
                      selector: (s) => s.isBuy,
                      builder: (context, isBuy) => SideToggle(
                        isBuy: isBuy,
                        buyLabel: l10n.buy,
                        sellLabel: l10n.sell,
                        onChanged: (buy) => _cubit.selectSide(
                          buy ? OrderSide.buy : OrderSide.sell,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.xl),
                    QuantityStepper(controller: _qty),
                    const SizedBox(height: AppSpace.lg),
                    const TicketSummary(),
                    const SizedBox(height: AppSpace.lg),
                    TicketPerformanceCard(
                      symbol: widget.symbol,
                      feed: _cubit.feed,
                    ),
                  ],
                ),
              ),
              ConfirmBar(onSubmit: _submit),
            ],
          ),
        ),
      ),
    );
  }
}
