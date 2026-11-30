import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/models/holding_model.dart';
import 'package:trading_app/features/portfolio/models/order_model.dart';
import 'package:trading_app/features/portfolio/models/wallet_model.dart';

/// Available sorting options for portfolio holdings list.
enum SortOption {
  /// Sort by unrealized profit & loss descending (highest gain first).
  pnlDesc,

  /// Sort by unrealized profit & loss ascending (highest loss first).
  pnlAsc,

  /// Sort alphabetically by stock ticker symbol (A to Z).
  symbolAsc,

  /// Sort by current total position market value descending.
  valueDesc,
}

/// Immutable state for [PortfolioCubit].
class PortfolioState extends Equatable {
  /// User's current wallet balance model.
  final WalletModel wallet;

  /// Current list of stock holdings positions.
  final List<HoldingModel> holdings;

  /// Chronological order execution history.
  final List<OrderModel> orders;

  /// Selected sorting option for displaying holdings.
  final SortOption sortOption;

  /// Whether portfolio data is currently loading from storage.
  final bool isLoading;

  /// Error message string if an operation failed, or null.
  final String? errorMessage;

  /// Creates a [PortfolioState] instance.
  const PortfolioState({
    this.wallet = const WalletModel(),
    this.holdings = const [],
    this.orders = const [],
    this.sortOption = SortOption.pnlDesc,
    this.isLoading = false,
    this.errorMessage,
  });

  /// Returns sorted list of holdings based on [sortOption] and live prices [ltpMap].
  List<HoldingModel> getSortedHoldings(Map<String, int> ltpMap) {
    final list = List<HoldingModel>.from(holdings);
    switch (sortOption) {
      case SortOption.pnlDesc:
        list.sort((a, b) {
          final ltpA = ltpMap[a.symbol] ?? a.avgCostPaise;
          final ltpB = ltpMap[b.symbol] ?? b.avgCostPaise;
          return b.unrealizedPnLPaise(ltpB).compareTo(a.unrealizedPnLPaise(ltpA));
        });
        break;
      case SortOption.pnlAsc:
        list.sort((a, b) {
          final ltpA = ltpMap[a.symbol] ?? a.avgCostPaise;
          final ltpB = ltpMap[b.symbol] ?? b.avgCostPaise;
          return a.unrealizedPnLPaise(ltpA).compareTo(b.unrealizedPnLPaise(ltpB));
        });
        break;
      case SortOption.symbolAsc:
        list.sort((a, b) => a.symbol.compareTo(b.symbol));
        break;
      case SortOption.valueDesc:
        list.sort((a, b) {
          final ltpA = ltpMap[a.symbol] ?? a.avgCostPaise;
          final ltpB = ltpMap[b.symbol] ?? b.avgCostPaise;
          return b.currentValuePaise(ltpB).compareTo(a.currentValuePaise(ltpA));
        });
        break;
    }
    return list;
  }

  /// Creates a copy of [PortfolioState] with updated field values.
  PortfolioState copyWith({
    WalletModel? wallet,
    List<HoldingModel>? holdings,
    List<OrderModel>? orders,
    SortOption? sortOption,
    bool? isLoading,
    String? errorMessage,
  }) {
    return PortfolioState(
      wallet: wallet ?? this.wallet,
      holdings: holdings ?? this.holdings,
      orders: orders ?? this.orders,
      sortOption: sortOption ?? this.sortOption,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        wallet,
        holdings,
        orders,
        sortOption,
        isLoading,
        errorMessage,
      ];
}

/// Cubit managing portfolio state (Wallet, Holdings, Orders, Sort).
class PortfolioCubit extends Cubit<PortfolioState> {
  /// Repository for portfolio storage and execution operations.
  final PortfolioRepository repository;

  /// Creates a [PortfolioCubit] with [repository].
  PortfolioCubit({required this.repository}) : super(const PortfolioState());

  /// Loads wallet, holdings, and order history from local storage.
  Future<void> loadPortfolio() async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final wallet = await repository.getWallet();
      final holdings = await repository.getHoldings();
      final orders = await repository.getOrders();
      emit(state.copyWith(
        wallet: wallet,
        holdings: holdings,
        orders: orders,
        isLoading: false,
      ));
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: 'Failed to load portfolio: ${e.toString()}',
      ));
    }
  }

  /// Updates the holdings sorting option.
  void changeHoldingsSort(SortOption option) {
    emit(state.copyWith(sortOption: option));
  }

  /// Executes a trade order (BUY or SELL) and reloads portfolio state.
  ///
  /// Returns the executed [OrderModel] on success.
  Future<OrderModel> executeOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
    required int pricePaise,
  }) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final OrderModel executedOrder;
      if (side == OrderSide.buy) {
        executedOrder = await repository.placeBuyOrder(
          symbol: symbol,
          quantity: quantity,
          pricePaise: pricePaise,
        );
      } else {
        executedOrder = await repository.placeSellOrder(
          symbol: symbol,
          quantity: quantity,
          pricePaise: pricePaise,
        );
      }
      await loadPortfolio();
      return executedOrder;
    } catch (e) {
      emit(state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      ));
      rethrow;
    }
  }
}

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
  final OrderModel? executedOrder;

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
    OrderModel? executedOrder,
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
  Future<OrderModel?> submitOrder({required int livePricePaise}) async {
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
