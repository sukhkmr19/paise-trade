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
  final Wallet wallet;
  final List<Holding> holdings;

  /// Newest first.
  final List<Order> orders;
  final SortOption sortOption;
  final bool isLoading;

  /// Last failure as a typed object (never a raw string); the UI maps it
  /// to localized text.
  final Object? error;

  const PortfolioState({
    this.wallet = const Wallet(),
    this.holdings = const [],
    this.orders = const [],
    this.sortOption = SortOption.pnlDesc,
    this.isLoading = false,
    this.error,
  });

  bool get hasError => error != null;

  /// Holdings sorted by [sortOption] using live marks [ltpMap].
  ///
  /// Sort keys are computed once per holding (O(n)), then sorted, instead
  /// of recomputing P&L inside the comparator. Ties break on
  /// symbol so the order is stable between re-sorts.
  List<Holding> getSortedHoldings(Map<String, int> ltpMap) {
    if (sortOption == SortOption.symbolAsc) {
      return [...holdings]..sort((a, b) => a.symbol.compareTo(b.symbol));
    }
    final keyed = [
      for (final h in holdings)
        (
          h,
          switch (sortOption) {
            SortOption.valueDesc => h.currentValuePaise(
              ltpMap[h.symbol] ?? h.avgCostPaise,
            ),
            _ => h.unrealizedPnLPaise(ltpMap[h.symbol] ?? h.avgCostPaise),
          },
        ),
    ];
    final asc = sortOption == SortOption.pnlAsc;
    keyed.sort((a, b) {
      final c = asc ? a.$2.compareTo(b.$2) : b.$2.compareTo(a.$2);
      return c != 0 ? c : a.$1.symbol.compareTo(b.$1.symbol);
    });
    return [for (final k in keyed) k.$1];
  }

  /// [clearError] must be explicit: changing the sort no longer silently
  /// wipes an error.
  PortfolioState copyWith({
    Wallet? wallet,
    List<Holding>? holdings,
    List<Order>? orders,
    SortOption? sortOption,
    bool? isLoading,
    Object? error,
    bool clearError = false,
  }) {
    return PortfolioState(
      wallet: wallet ?? this.wallet,
      holdings: holdings ?? this.holdings,
      orders: orders ?? this.orders,
      sortOption: sortOption ?? this.sortOption,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => [
    wallet,
    holdings,
    orders,
    sortOption,
    isLoading,
    error,
  ];
}

/// Portfolio state: wallet, holdings, orders, sort, errors.
class PortfolioCubit extends Cubit<PortfolioState> {
  final PortfolioRepository repository;

  PortfolioCubit({required this.repository}) : super(const PortfolioState());

  /// One storage read for everything.
  Future<void> loadPortfolio() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final snap = await repository.getSnapshot();
      emit(
        state.copyWith(
          wallet: snap.wallet,
          holdings: snap.holdings,
          orders: snap.orders,
          isLoading: false,
        ),
      );
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e));
    }
  }

  void changeHoldingsSort(SortOption option) =>
      emit(state.copyWith(sortOption: option));

  /// Places a market order and emits a single updated snapshot.
  ///
  /// Concurrent calls are safe: the repository serialises them, and each
  /// completes against the state left by the previous one. Avoids emitting an
  /// intermediate `isLoading: true` state so Holdings/Orders tabs don't rebuild
  /// twice per trade while the ticket handles its own busy state.
  Future<Order> executeOrder({
    required String symbol,
    required OrderSide side,
    required int quantity,
    required int pricePaise,
  }) async {
    try {
      final order = side == OrderSide.buy
          ? await repository.placeBuyOrder(
              symbol: symbol,
              quantity: quantity,
              pricePaise: pricePaise,
            )
          : await repository.placeSellOrder(
              symbol: symbol,
              quantity: quantity,
              pricePaise: pricePaise,
            );
      final snap = await repository.getSnapshot();
      emit(
        state.copyWith(
          wallet: snap.wallet,
          holdings: snap.holdings,
          orders: snap.orders,
          isLoading: false,
          clearError: true,
        ),
      );
      return order;
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e));
      rethrow;
    }
  }
}
