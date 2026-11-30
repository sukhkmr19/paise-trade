import 'package:trading_app/data/storage/local_store.dart';
import 'package:trading_app/features/portfolio/models/holding_model.dart';
import 'package:trading_app/features/portfolio/models/order_model.dart';
import 'package:trading_app/features/portfolio/models/wallet_model.dart';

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
abstract class PortfolioRepository {
  /// Retrieves the current wallet balance record.
  Future<WalletModel> getWallet();

  /// Retrieves all current stock holdings positions.
  Future<List<HoldingModel>> getHoldings();

  /// Retrieves the chronological order execution history (newest first).
  Future<List<OrderModel>> getOrders();

  /// Executes a BUY order for [quantity] shares of [symbol] at [pricePaise].
  ///
  /// Atomically validates funds, deducts wallet balance, adds/updates holdings,
  /// records order history, and persists state to encrypted local storage.
  ///
  /// Throws [InsufficientBalanceException] if order value exceeds wallet balance.
  /// Throws [ArgumentError] if [quantity] or [pricePaise] <= 0.
  Future<OrderModel> placeBuyOrder({
    required String symbol,
    required int quantity,
    required int pricePaise,
  });

  /// Executes a SELL order for [quantity] shares of [symbol] at [pricePaise].
  ///
  /// Atomically validates share holdings, calculates proportional cost reduction,
  /// credits wallet balance, reduces/removes holding, records order history,
  /// and persists state to encrypted local storage.
  ///
  /// Throws [InsufficientSharesException] if [quantity] exceeds held shares.
  /// Throws [ArgumentError] if [quantity] or [pricePaise] <= 0.
  Future<OrderModel> placeSellOrder({
    required String symbol,
    required int quantity,
    required int pricePaise,
  });

  /// Resets the portfolio back to initial starting state (for debug/testing).
  Future<void> clearPortfolio();
}

/// Production implementation of [PortfolioRepository] backed by [LocalStore].
///
/// All mutations execute atomically in memory and write out as a unified
/// JSON structure to `v1_portfolio` via [LocalStore.savePortfolio].
class PortfolioRepositoryImpl implements PortfolioRepository {
  /// Local storage instance for offline persistence.
  final LocalStore localStore;

  /// Creates a [PortfolioRepositoryImpl] with [localStore].
  PortfolioRepositoryImpl({required this.localStore});

  /// Helper to fetch raw portfolio data JSON map from storage.
  Future<Map<String, dynamic>> _getRawPortfolioData() async {
    return await localStore.loadPortfolio();
  }

  @override
  Future<WalletModel> getWallet() async {
    final data = await _getRawPortfolioData();
    return WalletModel.fromJson(data);
  }

  @override
  Future<List<HoldingModel>> getHoldings() async {
    final data = await _getRawPortfolioData();
    final rawList = data['holdings'] as List<dynamic>? ?? [];
    return rawList
        .map((e) => HoldingModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<List<OrderModel>> getOrders() async {
    final data = await _getRawPortfolioData();
    final rawList = data['orders'] as List<dynamic>? ?? [];
    final orders = rawList
        .map((e) => OrderModel.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    // Sort chronological newest first
    orders.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return orders;
  }

  @override
  Future<OrderModel> placeBuyOrder({
    required String symbol,
    required int quantity,
    required int pricePaise,
  }) async {
    if (quantity <= 0) {
      throw ArgumentError('Quantity must be greater than 0');
    }
    if (pricePaise <= 0) {
      throw ArgumentError('Price must be greater than 0');
    }

    final orderValuePaise = quantity * pricePaise;
    final currentWallet = await getWallet();

    if (orderValuePaise > currentWallet.balancePaise) {
      throw InsufficientBalanceException(
        availablePaise: currentWallet.balancePaise,
        requiredPaise: orderValuePaise,
      );
    }

    final currentHoldings = await getHoldings();
    final currentOrders = await getOrders();

    // 1. Deduct wallet funds
    final updatedWalletPaise = currentWallet.balancePaise - orderValuePaise;

    // 2. Add/Update holding position
    final holdingIndex =
        currentHoldings.indexWhere((h) => h.symbol == symbol);
    final updatedHoldings = List<HoldingModel>.from(currentHoldings);

    if (holdingIndex >= 0) {
      final existing = currentHoldings[holdingIndex];
      updatedHoldings[holdingIndex] = HoldingModel(
        symbol: symbol,
        quantity: existing.quantity + quantity,
        totalCostPaise: existing.totalCostPaise + orderValuePaise,
      );
    } else {
      updatedHoldings.add(
        HoldingModel(
          symbol: symbol,
          quantity: quantity,
          totalCostPaise: orderValuePaise,
        ),
      );
    }

    // 3. Create order record
    final newOrder = OrderModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      symbol: symbol,
      side: OrderSide.buy,
      quantity: quantity,
      pricePaise: pricePaise,
      timestamp: DateTime.now(),
    );

    final updatedOrders = List<OrderModel>.from(currentOrders)..add(newOrder);

    // 4. Save ALL THREE atomically
    final payload = {
      'balancePaise': updatedWalletPaise,
      'holdings': updatedHoldings.map((h) => h.toJson()).toList(),
      'orders': updatedOrders.map((o) => o.toJson()).toList(),
    };

    await localStore.savePortfolio(payload);
    return newOrder;
  }

  @override
  Future<OrderModel> placeSellOrder({
    required String symbol,
    required int quantity,
    required int pricePaise,
  }) async {
    if (quantity <= 0) {
      throw ArgumentError('Quantity must be greater than 0');
    }
    if (pricePaise <= 0) {
      throw ArgumentError('Price must be greater than 0');
    }

    final currentHoldings = await getHoldings();
    final holdingIndex =
        currentHoldings.indexWhere((h) => h.symbol == symbol);

    if (holdingIndex < 0) {
      throw InsufficientSharesException(
        availableShares: 0,
        requestedShares: quantity,
      );
    }

    final existing = currentHoldings[holdingIndex];
    if (quantity > existing.quantity) {
      throw InsufficientSharesException(
        availableShares: existing.quantity,
        requestedShares: quantity,
      );
    }

    final orderValuePaise = quantity * pricePaise;
    final currentWallet = await getWallet();
    final currentOrders = await getOrders();

    // Calculate proportional cost removed
    // Formula: (totalCost * quantity) ~/ heldQty
    final removedCostPaise =
        (existing.totalCostPaise * quantity) ~/ existing.quantity;

    // 1. Credit wallet funds
    final updatedWalletPaise = currentWallet.balancePaise + orderValuePaise;

    // 2. Reduce/Remove holding position
    final updatedHoldings = List<HoldingModel>.from(currentHoldings);
    final remainingQty = existing.quantity - quantity;

    if (remainingQty == 0) {
      updatedHoldings.removeAt(holdingIndex);
    } else {
      updatedHoldings[holdingIndex] = HoldingModel(
        symbol: symbol,
        quantity: remainingQty,
        totalCostPaise: existing.totalCostPaise - removedCostPaise,
      );
    }

    // 3. Create order record
    final newOrder = OrderModel(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      symbol: symbol,
      side: OrderSide.sell,
      quantity: quantity,
      pricePaise: pricePaise,
      timestamp: DateTime.now(),
    );

    final updatedOrders = List<OrderModel>.from(currentOrders)..add(newOrder);

    // 4. Save ALL THREE atomically
    final payload = {
      'balancePaise': updatedWalletPaise,
      'holdings': updatedHoldings.map((h) => h.toJson()).toList(),
      'orders': updatedOrders.map((o) => o.toJson()).toList(),
    };

    await localStore.savePortfolio(payload);
    return newOrder;
  }

  @override
  Future<void> clearPortfolio() async {
    await localStore.savePortfolio({
      'balancePaise': 100000000,
      'holdings': [],
      'orders': [],
    });
  }
}
