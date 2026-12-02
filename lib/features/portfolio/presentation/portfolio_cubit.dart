import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:paise_trade/features/portfolio/domain/portfolio_repository.dart';
import 'package:paise_trade/features/portfolio/domain/holding.dart';
import 'package:paise_trade/features/portfolio/domain/order.dart';
import 'package:paise_trade/features/portfolio/domain/valuation.dart';
import 'package:paise_trade/features/portfolio/domain/wallet.dart';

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

  /// Errors are kept unless [clearError] is true.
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
    final Order order;
    try {
      order = side == OrderSide.buy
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
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e));
      rethrow;
    }
    // The order is saved at this point. A failed refresh must not report it
    // as failed, or the user would place it again.
    try {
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
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e));
    }
    return order;
  }

  /// Adds [amountPaise] to the wallet balance and updates [PortfolioState].
  Future<Wallet> topUpWallet(int amountPaise) async {
    try {
      final wallet = await repository.topUpWallet(amountPaise);
      emit(state.copyWith(wallet: wallet, clearError: true));
      return wallet;
    } catch (e) {
      emit(state.copyWith(error: e));
      rethrow;
    }
  }

  /// Resets wallet, holdings, and orders back to initial starting funds.
  Future<void> resetPortfolio() async {
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      await repository.clearPortfolio();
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
      rethrow;
    }
  }
}
