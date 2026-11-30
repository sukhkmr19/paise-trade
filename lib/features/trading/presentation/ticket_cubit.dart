import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/presentation/portfolio_cubit.dart';

/// State for [TicketCubit] managing the buy/sell order ticket form.
class TicketState extends Equatable {
  /// Order trade side (buy or sell).
  final OrderSide side;

  /// Quantity of shares entered.
  final int quantity;

  /// Submitting status guard flag.
  final bool isSubmitting;

  /// Validation error message if form inputs are invalid.
  final String? validationError;

  /// Executed order result on success.
  final Order? executedOrder;

  /// Creates a [TicketState] instance.
  const TicketState({
    this.side = OrderSide.buy,
    this.quantity = 1,
    this.isSubmitting = false,
    this.validationError,
    this.executedOrder,
  });

  /// Creates a copy of [TicketState] with updated field values.
  TicketState copyWith({
    OrderSide? side,
    int? quantity,
    bool? isSubmitting,
    String? validationError,
    Order? executedOrder,
  }) {
    return TicketState(
      side: side ?? this.side,
      quantity: quantity ?? this.quantity,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      validationError: validationError,
      executedOrder: executedOrder ?? this.executedOrder,
    );
  }

  @override
  List<Object?> get props => [
        side,
        quantity,
        isSubmitting,
        validationError,
        executedOrder,
      ];
}

/// Cubit managing state and validations for the Buy/Sell Ticket UI.
class TicketCubit extends Cubit<TicketState> {
  /// Target stock symbol ticker for the ticket.
  final String symbol;

  /// Reference to parent [PortfolioCubit] for order execution.
  final PortfolioCubit portfolioCubit;

  /// Creates a [TicketCubit] for [symbol] with [portfolioCubit].
  TicketCubit({
    required this.symbol,
    required this.portfolioCubit,
    OrderSide initialSide = OrderSide.buy,
  }) : super(TicketState(side: initialSide));

  /// Switches order side between [OrderSide.buy] and [OrderSide.sell].
  void setSide(OrderSide side) {
    emit(state.copyWith(side: side, validationError: null));
  }

  /// Updates quantity of shares to trade.
  void setQuantity(int quantity) {
    emit(state.copyWith(quantity: quantity, validationError: null));
  }

  /// Validates inputs against current live price [livePricePaise] and wallet/holdings.
  ///
  /// Returns error string if invalid, or null if valid.
  String? validate({required int livePricePaise}) {
    if (state.quantity <= 0) {
      return 'Quantity must be greater than 0';
    }

    final orderValuePaise = state.quantity * livePricePaise;
    final wallet = portfolioCubit.state.wallet;
    final holdings = portfolioCubit.state.holdings;

    if (state.side == OrderSide.buy) {
      if (orderValuePaise > wallet.balancePaise) {
        return 'Insufficient wallet balance (Available: ${wallet.balancePaise}, Required: $orderValuePaise)';
      }
    } else {
      final holdingIndex = holdings.indexWhere((h) => h.symbol == symbol);
      final heldQty = holdingIndex >= 0 ? holdings[holdingIndex].quantity : 0;
      if (state.quantity > heldQty) {
        return 'Cannot sell more than held quantity ($heldQty shares available)';
      }
    }

    return null;
  }

  /// Submits order to [PortfolioCubit] with live price [livePricePaise].
  Future<Order?> submitOrder({required int livePricePaise}) async {
    if (state.isSubmitting) return null; // Double-tap guard

    final error = validate(livePricePaise: livePricePaise);
    if (error != null) {
      emit(state.copyWith(validationError: error));
      return null;
    }

    emit(state.copyWith(isSubmitting: true, validationError: null));

    try {
      final order = await portfolioCubit.executeOrder(
        symbol: symbol,
        side: state.side,
        quantity: state.quantity,
        pricePaise: livePricePaise,
      );
      emit(state.copyWith(isSubmitting: false, executedOrder: order));
      return order;
    } catch (e) {
      emit(state.copyWith(
        isSubmitting: false,
        validationError: e.toString().replaceAll('Exception: ', ''),
      ));
      return null;
    }
  }
}
