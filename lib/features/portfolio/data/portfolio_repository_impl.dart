import 'package:trading_app/core/async/serial_executor.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/core/storage/persistence_exception.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/domain/wallet.dart';
import 'package:trading_app/features/portfolio/domain/order_rejection.dart';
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

  /// Serialises mutations so two quick orders can never read the same
  /// balance and overwrite each other (lost update).
  final _serialExec = SerialExecutor();
  int _orderSeq = 0;

  Future<T> _serial<T>(Future<T> Function() action) => _serialExec.run(action);

  Future<Map<String, dynamic>> _getRawPortfolioData() =>
      localStore.loadPortfolio();

  /// Maps a JSON list, skipping (not crashing on) individually corrupt items.
  List<T> _parseList<T>(
    Object? raw,
    T Function(Map<String, dynamic>) parse,
    String what,
  ) {
    if (raw is! List) return <T>[];
    final out = <T>[];
    for (final e in raw) {
      try {
        if (e is Map) out.add(parse(Map<String, dynamic>.from(e)));
      } catch (e, st) {
        // Corrupt entry: skip it so the rest of the portfolio stays usable,
        // but report it.
        localStore.reporter.report(e, st, context: 'Skipped corrupt $what');
      }
    }
    return out;
  }

  /// One read + one decode for the whole snapshot.
  Future<(Wallet, List<Holding>, List<Order>)> _snapshot() async {
    final data = await _getRawPortfolioData();
    return (
      WalletJson.fromJson(data),
      _parseList(data['holdings'], HoldingJson.fromJson, 'holding'),
      _parseList(data['orders'], OrderJson.fromJson, 'order'),
    );
  }

  String _newOrderId(DateTime now) =>
      '${now.microsecondsSinceEpoch}-${_orderSeq++}';

  Future<void> _persist(
    int balancePaise,
    List<Holding> holdings,
    List<Order> orders,
  ) async {
    final ok = await localStore.savePortfolio({
      'balancePaise': balancePaise,
      'holdings': holdings.map((h) => h.toJson()).toList(),
      'orders': orders.map((o) => o.toJson()).toList(),
    });
    // Never confirm an order that was not saved.
    if (!ok) throw const PersistenceException(LocalStore.portfolioKey);
  }

  @override
  Future<PortfolioSnapshot> getSnapshot() async {
    final (w, h, o) = await _snapshot();
    o.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return PortfolioSnapshot(w, h, o);
  }

  @override
  Future<Order> placeBuyOrder({
    required String symbol,
    required int quantity,
    required int pricePaise,
  }) => _serial(() async {
    _checkArgs(quantity, pricePaise);
    final (wallet, holdings, orders) = await _snapshot();
    final value = quantity * pricePaise;
    if (value > wallet.balancePaise) {
      throw OrderRejectedException(
        InsufficientBalance(
          availablePaise: wallet.balancePaise,
          requiredPaise: value,
        ),
      );
    }
    final updated = List<Holding>.from(holdings);
    final i = updated.indexWhere((h) => h.symbol == symbol);
    if (i >= 0) {
      final h = updated[i];
      updated[i] = Holding(
        symbol: symbol,
        quantity: h.quantity + quantity,
        totalCostPaise: h.totalCostPaise + value,
      );
    } else {
      updated.add(
        Holding(symbol: symbol, quantity: quantity, totalCostPaise: value),
      );
    }
    final order = _order(symbol, OrderSide.buy, quantity, pricePaise);
    await _persist(wallet.balancePaise - value, updated, [order, ...orders]);
    return order;
  });

  @override
  Future<Order> placeSellOrder({
    required String symbol,
    required int quantity,
    required int pricePaise,
  }) => _serial(() async {
    _checkArgs(quantity, pricePaise);
    final (wallet, holdings, orders) = await _snapshot();
    final i = holdings.indexWhere((h) => h.symbol == symbol);
    final held = i < 0 ? 0 : holdings[i].quantity;
    if (i < 0 || quantity > held) {
      throw OrderRejectedException(InsufficientHolding(heldQuantity: held));
    }
    final h = holdings[i];
    final updated = List<Holding>.from(holdings);
    // Proportional cost removed: totalCost * q ~/ qty (all of it when
    // selling to zero). The product can exceed 2^63 (cost up to 1e15 x qty
    // up to 1e6), so use BigInt.
    final removedCost = h.quantity == quantity
        ? h.totalCostPaise
        : (BigInt.from(h.totalCostPaise) *
                  BigInt.from(quantity) ~/
                  BigInt.from(h.quantity))
              .toInt();
    if (h.quantity == quantity) {
      updated.removeAt(i);
    } else {
      updated[i] = Holding(
        symbol: symbol,
        quantity: h.quantity - quantity,
        totalCostPaise: h.totalCostPaise - removedCost,
      );
    }
    final order = _order(
      symbol,
      OrderSide.sell,
      quantity,
      pricePaise,
      realizedPnlPaise: quantity * pricePaise - removedCost,
    );
    await _persist(wallet.balancePaise + quantity * pricePaise, updated, [
      order,
      ...orders,
    ]);
    return order;
  });

  /// Guards the data layer independently of the UI:
  /// qty <= 1e6 and price <= Rs 1 crore keep qty x price < 2^53.
  static void _checkArgs(int quantity, int pricePaise) {
    if (quantity <= 0 || quantity > Order.maxQuantity) {
      throw ArgumentError.value(quantity, 'quantity', 'out of range');
    }
    if (pricePaise <= 0 || pricePaise > Order.maxPricePaise) {
      throw ArgumentError.value(pricePaise, 'pricePaise', 'out of range');
    }
  }

  Order _order(
    String symbol,
    OrderSide side,
    int qty,
    int price, {
    int? realizedPnlPaise,
  }) {
    final now = DateTime.now();
    return Order(
      id: _newOrderId(now),
      symbol: symbol,
      side: side,
      quantity: qty,
      pricePaise: price,
      timestamp: now,
      realizedPnlPaise: realizedPnlPaise,
    );
  }

  @override
  Future<Wallet> topUpWallet(int amountPaise) => _serial(() async {
    if (amountPaise <= 0 || amountPaise > AppConstants.maxWalletBalancePaise) {
      throw ArgumentError.value(amountPaise, 'amountPaise', 'out of range');
    }
    final (wallet, holdings, orders) = await _snapshot();
    final nextBalance = wallet.balancePaise + amountPaise;
    if (nextBalance > AppConstants.maxWalletBalancePaise) {
      throw ArgumentError.value(
        amountPaise,
        'amountPaise',
        'exceeds max wallet balance',
      );
    }
    await _persist(nextBalance, holdings, orders);
    return Wallet(balancePaise: nextBalance);
  });

  @override
  Future<void> clearPortfolio() =>
      _serial(() => _persist(AppConstants.startingWalletBalancePaise, [], []));
}
