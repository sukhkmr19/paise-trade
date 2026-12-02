import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paise_trade/core/storage/local_store.dart';
import 'package:paise_trade/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:paise_trade/features/portfolio/domain/order.dart';
import 'package:paise_trade/features/portfolio/domain/valuation.dart';
import 'package:paise_trade/features/portfolio/presentation/portfolio_cubit.dart';

void main() {
  late LocalStore localStore;
  late PortfolioRepositoryImpl repository;
  late PortfolioCubit portfolioCubit;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    localStore = LocalStore(prefs: prefs);
    repository = PortfolioRepositoryImpl(localStore: localStore);
    portfolioCubit = PortfolioCubit(repository: repository);
  });

  tearDown(() async {
    await portfolioCubit.close();
  });

  group('PortfolioCubit Tests', () {
    test(
      'loadPortfolio loads initial wallet balance and empty holdings/orders',
      () async {
        await portfolioCubit.loadPortfolio();

        expect(portfolioCubit.state.wallet.balancePaise, equals(100000000));
        expect(portfolioCubit.state.holdings, isEmpty);
        expect(portfolioCubit.state.orders, isEmpty);
      },
    );

    test('changeHoldingsSort updates sort option in state', () {
      portfolioCubit.changeHoldingsSort(SortOption.symbolAsc);
      expect(portfolioCubit.state.sortOption, equals(SortOption.symbolAsc));
    });

    test('executeOrder places buy order and updates portfolio state', () async {
      await portfolioCubit.loadPortfolio();

      final order = await portfolioCubit.executeOrder(
        symbol: 'TCS',
        side: OrderSide.buy,
        quantity: 5,
        pricePaise: 400000, // ₹4,000 * 5 = ₹20,000 (2,000,000 paise)
      );

      expect(order.symbol, equals('TCS'));
      expect(portfolioCubit.state.wallet.balancePaise, equals(98000000));
      expect(portfolioCubit.state.holdings.length, equals(1));
      expect(portfolioCubit.state.orders.length, equals(1));
    });
  });
}
