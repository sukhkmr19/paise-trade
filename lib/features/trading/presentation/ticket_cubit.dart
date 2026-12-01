import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/presentation/portfolio_cubit.dart';
import 'package:trading_app/features/trading/domain/order_validator.dart';

const _validator = OrderValidator();

/// Why the ticket currently cannot submit. The UI maps it to text.
sealed class TicketIssue {
  const TicketIssue();
}

class PriceUnavailable extends TicketIssue {
  const PriceUnavailable();
}

class EmptyQuantity extends TicketIssue {
  const EmptyQuantity();
}

class Rejected extends TicketIssue {
  final OrderRejection rejection;
  const Rejected(this.rejection);
}

/// One-off result of a submit attempt, consumed by a BlocListener.
sealed class TicketOutcome {
  const TicketOutcome();
}

class SubmitBlocked extends TicketOutcome {
  final TicketIssue issue;
  const SubmitBlocked(this.issue);
}

class OrderPlaced extends TicketOutcome {
  final Order order;
  final int walletBalancePaise;
  const OrderPlaced(this.order, this.walletBalancePaise);
}

class OrderFailed extends TicketOutcome {
  final Object error;
  const OrderFailed(this.error);
}

/// editing -> submitting -> placed; a failed submit returns to editing.
enum TicketPhase { editing, submitting, placed }

class TicketState {
  final OrderSide side;
  final String qtyText;
  final Quote quote;
  final int cashPaise;
  final int heldQuantity;
  final TicketPhase phase;
  final TicketOutcome? outcome;

  const TicketState({
    required this.side,
    required this.qtyText,
    required this.quote,
    required this.cashPaise,
    required this.heldQuantity,
    this.phase = TicketPhase.editing,
    this.outcome,
  });

  /// True from submit until the ticket closes (the button keeps its spinner
  /// after a fill, while the confirmation screen opens).
  bool get isSubmitting => phase != TicketPhase.editing;
  bool get submitted => phase == TicketPhase.placed;
  bool get isBuy => side == OrderSide.buy;
  int get quantity => int.tryParse(qtyText.trim()) ?? 0;
  int get ltpPaise => quote.ltpPaise;
  int get orderValuePaise => quantity * ltpPaise;
  int get cashAfterPaise =>
      isBuy ? cashPaise - orderValuePaise : cashPaise + orderValuePaise;

  int get maxQuantity =>
      (isBuy ? (ltpPaise == 0 ? 0 : cashPaise ~/ ltpPaise) : heldQuantity)
          .clamp(0, Order.maxQuantity);

  /// Domain validation for the current inputs; null once submitted.
  OrderRejection? get rejection => submitted
      ? null
      : _validator.validate(
          side: side,
          quantity: quantity,
          ltpPaise: ltpPaise,
          balancePaise: cashPaise,
          heldQuantity: heldQuantity,
        );

  bool get hasQtyInputError => qtyText.trim().isNotEmpty && rejection != null;

  TicketIssue? get issue {
    if (submitted) return null;
    if (!quote.isAvailable) return const PriceUnavailable();
    if (qtyText.trim().isEmpty) return const EmptyQuantity();
    final r = rejection;
    return r == null ? null : Rejected(r);
  }

  bool get canSubmit => issue == null && !isSubmitting;

  TicketState copyWith({
    OrderSide? side,
    String? qtyText,
    Quote? quote,
    int? cashPaise,
    int? heldQuantity,
    TicketPhase? phase,
    TicketOutcome? outcome,
  }) => TicketState(
    side: side ?? this.side,
    qtyText: qtyText ?? this.qtyText,
    quote: quote ?? this.quote,
    cashPaise: cashPaise ?? this.cashPaise,
    heldQuantity: heldQuantity ?? this.heldQuantity,
    phase: phase ?? this.phase,
    // Outcomes are one-shot: only set by the emit that produced them.
    outcome: outcome,
  );
}

/// Owns the ticket's inputs, derived values, validation and submission.
class TicketCubit extends Cubit<TicketState> {
  final String symbol;
  final MarketFeed feed;
  final PortfolioCubit portfolio;
  late final StreamSubscription<PortfolioState> _portfolioSub;

  TicketCubit({
    required this.symbol,
    required this.feed,
    required this.portfolio,
  }) : super(
         TicketState(
           side: OrderSide.buy,
           qtyText: '1',
           quote: feed.latest(symbol),
           cashPaise: portfolio.state.wallet.balancePaise,
           heldQuantity: _heldIn(portfolio.state, symbol),
         ),
       ) {
    feed.watch(symbol).addListener(_onQuote);
    _portfolioSub = portfolio.stream.listen(_onPortfolio);
  }

  static int _heldIn(PortfolioState s, String symbol) =>
      s.holdings.where((h) => h.symbol == symbol).firstOrNull?.quantity ?? 0;

  void _onQuote() => emit(state.copyWith(quote: feed.latest(symbol)));

  void _onPortfolio(PortfolioState s) {
    final cash = s.wallet.balancePaise;
    final held = _heldIn(s, symbol);
    if (cash == state.cashPaise && held == state.heldQuantity) return;
    emit(state.copyWith(cashPaise: cash, heldQuantity: held));
  }

  void selectSide(OrderSide side) {
    if (side != state.side) emit(state.copyWith(side: side));
  }

  void quantityChanged(String text) {
    if (text != state.qtyText) emit(state.copyWith(qtyText: text));
  }

  void setQuantity(int q) => quantityChanged(q <= 0 ? '' : '$q');

  void increment() => setQuantity(state.quantity + 1);

  void decrement() {
    if (state.quantity > 1) setQuantity(state.quantity - 1);
  }

  void setMax() {
    if (state.maxQuantity > 0) setQuantity(state.maxQuantity);
  }

  /// Executes at the LTP of the moment of submission and re-validates with
  /// it. A second call while one is in flight is ignored. The returned
  /// outcome is also emitted (unless the cubit was closed meanwhile).
  Future<TicketOutcome?> submit() async {
    if (state.phase != TicketPhase.editing) return null;
    final quote = feed.latest(symbol);
    if (!quote.isAvailable) {
      return _emitOutcome(const SubmitBlocked(PriceUnavailable()));
    }
    final ltp = quote.ltpPaise;
    final side = state.side;
    final qty = state.quantity;
    final rejection = _validator.validate(
      side: side,
      quantity: qty,
      ltpPaise: ltp,
      balancePaise: portfolio.state.wallet.balancePaise,
      heldQuantity: _heldIn(portfolio.state, symbol),
    );
    if (rejection != null) {
      return _emitOutcome(SubmitBlocked(Rejected(rejection)));
    }

    emit(state.copyWith(phase: TicketPhase.submitting));
    try {
      final order = await portfolio.executeOrder(
        symbol: symbol,
        side: side,
        quantity: qty,
        pricePaise: ltp,
      );
      final outcome = OrderPlaced(order, portfolio.state.wallet.balancePaise);
      if (!isClosed) {
        emit(state.copyWith(phase: TicketPhase.placed, outcome: outcome));
      }
      return outcome;
    } catch (e) {
      final outcome = OrderFailed(e);
      if (!isClosed) {
        emit(state.copyWith(phase: TicketPhase.editing, outcome: outcome));
      }
      return outcome;
    }
  }

  TicketOutcome _emitOutcome(TicketOutcome outcome) {
    emit(state.copyWith(outcome: outcome));
    return outcome;
  }

  @override
  Future<void> close() async {
    feed.watch(symbol).removeListener(_onQuote);
    await _portfolioSub.cancel();
    return super.close();
  }
}
