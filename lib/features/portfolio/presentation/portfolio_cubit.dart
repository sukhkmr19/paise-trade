import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/features/portfolio/domain/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/domain/wallet.dart';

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
  final Wallet wallet;

  /// Current list of stock holdings positions.
  final List<Holding> holdings;

  /// Chronological order execution history.
  final List<Order> orders;

  /// Selected sorting option for displaying holdings.
  final SortOption sortOption;

  /// Whether portfolio data is currently loading from storage.
  final bool isLoading;

  /// Error message string if an operation failed, or null.
  final String? errorMessage;

  /// Creates a [PortfolioState] instance.
  const PortfolioState({
    this.wallet = const Wallet(),
    this.holdings = const [],
    this.orders = const [],
    this.sortOption = SortOption.pnlDesc,
    this.isLoading = false,
    this.errorMessage,
  });

  /// Returns sorted list of holdings based on [sortOption] and live prices [ltpMap].
  List<Holding> getSortedHoldings(Map<String, int> ltpMap) {
    final list = List<Holding>.from(holdings);
    switch (sortOption) {
      case SortOption.pnlDesc:
        list.sort((a, b) {
          final ltpA = ltpMap[a.symbol] ?? a.avgCostPaise;
          final ltpB = ltpMap[b.symbol] ?? b.avgCostPaise;
          return b
              .unrealizedPnLPaise(ltpB)
              .compareTo(a.unrealizedPnLPaise(ltpA));
        });
        break;
      case SortOption.pnlAsc:
        list.sort((a, b) {
          final ltpA = ltpMap[a.symbol] ?? a.avgCostPaise;
          final ltpB = ltpMap[b.symbol] ?? b.avgCostPaise;
          return a
              .unrealizedPnLPaise(ltpA)
              .compareTo(b.unrealizedPnLPaise(ltpB));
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
    Wallet? wallet,
    List<Holding>? holdings,
    List<Order>? orders,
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
      emit(
        state.copyWith(
          wallet: wallet,
          holdings: holdings,
          orders: orders,
          isLoading: false,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Failed to load portfolio: ${e.toString()}',
        ),
      );
    }
  }

  /// Updates the holdings sorting option.
  void changeHoldingsSort(SortOption option) {
    emit(state.copyWith(sortOption: option));
  }

  /// Executes a trade order (BUY or SELL) and reloads portfolio state.
  ///
  /// Returns the executed [Order] on success.
  Future<Order> executeOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
    required int pricePaise,
  }) async {
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      final Order executedOrder;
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
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      rethrow;
    }
  }
}
