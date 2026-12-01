import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/domain/wallet.dart';

/// Everything the portfolio screens need, read from storage in one go.
class PortfolioSnapshot {
  final Wallet wallet;
  final List<Holding> holdings;

  /// Newest first.
  final List<Order> orders;
  const PortfolioSnapshot(this.wallet, this.holdings, this.orders);
}

abstract class PortfolioRepository {
  /// Wallet, holdings and orders from a single storage read.
  Future<PortfolioSnapshot> getSnapshot();

  /// Executes a BUY order for [quantity] shares of [symbol] at [pricePaise].
  ///
  /// Atomically validates funds, deducts wallet balance, adds/updates holdings,
  /// records order history, and persists state to local storage.
  ///
  /// Throws [OrderRejectedException] with [InsufficientBalance] if order value exceeds wallet balance.
  /// Throws [ArgumentError] if [quantity] or [pricePaise] <= 0.
  Future<Order> placeBuyOrder({
    required String symbol,
    required int quantity,
    required int pricePaise,
  });

  /// Executes a SELL order for [quantity] shares of [symbol] at [pricePaise].
  ///
  /// Atomically validates share holdings, calculates proportional cost reduction,
  /// credits wallet balance, reduces/removes holding, records order history,
  /// and persists state to local storage.
  ///
  /// Throws [OrderRejectedException] with [InsufficientHolding] if [quantity] exceeds held shares.
  /// Throws [ArgumentError] if [quantity] or [pricePaise] <= 0.
  Future<Order> placeSellOrder({
    required String symbol,
    required int quantity,
    required int pricePaise,
  });

  /// Adds [amountPaise] funds to the virtual wallet balance atomically.
  ///
  /// Throws [ArgumentError] if [amountPaise] <= 0 or exceeds safe balance limits.
  Future<Wallet> topUpWallet(int amountPaise);

  /// Resets the portfolio back to initial starting state (for debug/testing).
  Future<void> clearPortfolio();
}
