import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/domain/wallet.dart';

/// Exception thrown when an order execution fails due to insufficient wallet funds.
class InsufficientBalanceException implements Exception {
  /// Available wallet balance in integer paise.
  final int availablePaise;

  /// Required order value in integer paise.
  final int requiredPaise;

  /// Creates an [InsufficientBalanceException] with details.
  const InsufficientBalanceException({
    required this.availablePaise,
    required this.requiredPaise,
  });

  @override
  String toString() =>
      'Insufficient balance: Available paise: $availablePaise, Required paise: $requiredPaise';
}

/// Exception thrown when attempting to sell more shares than currently held.
class InsufficientSharesException implements Exception {
  /// Number of shares available in portfolio holdings.
  final int availableShares;

  /// Number of shares requested to sell.
  final int requestedShares;

  /// Creates an [InsufficientSharesException] with details.
  const InsufficientSharesException({
    required this.availableShares,
    required this.requestedShares,
  });

  @override
  String toString() =>
      'Insufficient shares: Available: $availableShares, Requested: $requestedShares';
}

/// Abstract contract for portfolio data operations (Wallet, Holdings, Order History).
///
/// Ensures offline-first atomic persistence where wallet balance, holdings positions,
/// and order execution records are mutated and stored together in local storage.
/// Everything the portfolio screens need, read from storage in one go.
class PortfolioSnapshot {
  final Wallet wallet;
  final List<Holding> holdings;

  /// Newest first.
  final List<Order> orders;
  const PortfolioSnapshot(this.wallet, this.holdings, this.orders);
}

abstract class PortfolioRepository {
  /// Wallet, holdings and orders from a single storage read (review #8/#9).
  Future<PortfolioSnapshot> getSnapshot();

  /// Retrieves the current wallet balance record.
  Future<Wallet> getWallet();

  /// Retrieves all current stock holdings positions.
  Future<List<Holding>> getHoldings();

  /// Retrieves the chronological order execution history (newest first).
  Future<List<Order>> getOrders();

  /// Executes a BUY order for [quantity] shares of [symbol] at [pricePaise].
  ///
  /// Atomically validates funds, deducts wallet balance, adds/updates holdings,
  /// records order history, and persists state to local storage.
  ///
  /// Throws [InsufficientBalanceException] if order value exceeds wallet balance.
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
  /// Throws [InsufficientSharesException] if [quantity] exceeds held shares.
  /// Throws [ArgumentError] if [quantity] or [pricePaise] <= 0.
  Future<Order> placeSellOrder({
    required String symbol,
    required int quantity,
    required int pricePaise,
  });

  /// Resets the portfolio back to initial starting state (for debug/testing).
  Future<void> clearPortfolio();
}
