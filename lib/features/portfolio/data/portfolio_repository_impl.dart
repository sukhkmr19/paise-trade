import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/domain/wallet.dart';
import 'package:trading_app/features/portfolio/domain/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/data/portfolio_json.dart';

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
  Future<Wallet> getWallet() async {
    final data = await _getRawPortfolioData();
    return WalletJson.fromJson(data);
  }

  @override
  Future<List<Holding>> getHoldings() async {
    final data = await _getRawPortfolioData();
    final rawList = data['holdings'] as List<dynamic>? ?? [];
    return rawList
        .map((e) => HoldingJson.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<List<Order>> getOrders() async {
    final data = await _getRawPortfolioData();
    final rawList = data['orders'] as List<dynamic>? ?? [];
    final orders = rawList
        .map((e) => OrderJson.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    // Sort chronological newest first
    orders.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return orders;
  }

  @override
  Future<Order> placeBuyOrder({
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
    final updatedHoldings = List<Holding>.from(currentHoldings);

    if (holdingIndex >= 0) {
      final existing = currentHoldings[holdingIndex];
      updatedHoldings[holdingIndex] = Holding(
        symbol: symbol,
        quantity: existing.quantity + quantity,
        totalCostPaise: existing.totalCostPaise + orderValuePaise,
      );
    } else {
      updatedHoldings.add(
        Holding(
          symbol: symbol,
          quantity: quantity,
          totalCostPaise: orderValuePaise,
        ),
      );
    }

    // 3. Create order record
    final newOrder = Order(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      symbol: symbol,
      side: OrderSide.buy,
      quantity: quantity,
      pricePaise: pricePaise,
      timestamp: DateTime.now(),
    );

    final updatedOrders = List<Order>.from(currentOrders)..add(newOrder);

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
  Future<Order> placeSellOrder({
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
    final updatedHoldings = List<Holding>.from(currentHoldings);
    final remainingQty = existing.quantity - quantity;

    if (remainingQty == 0) {
      updatedHoldings.removeAt(holdingIndex);
    } else {
      updatedHoldings[holdingIndex] = Holding(
        symbol: symbol,
        quantity: remainingQty,
        totalCostPaise: existing.totalCostPaise - removedCostPaise,
      );
    }

    // 3. Create order record
    final newOrder = Order(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      symbol: symbol,
      side: OrderSide.sell,
      quantity: quantity,
      pricePaise: pricePaise,
      timestamp: DateTime.now(),
    );

    final updatedOrders = List<Order>.from(currentOrders)..add(newOrder);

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
