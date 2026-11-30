import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/presentation/portfolio_cubit.dart';
import 'package:trading_app/features/trading/presentation/ticket_cubit.dart';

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

  tearDown(() {
    portfolioCubit.close();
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

  group('TicketCubit Tests', () {
    test(
      'TicketCubit validates buy order inputs against available balance',
      () async {
        await portfolioCubit.loadPortfolio();

        final ticketCubit = TicketCubit(
          symbol: 'RELIANCE',
          portfolioCubit: portfolioCubit,
        );

        // Quantity <= 0
        ticketCubit.setQuantity(0);
        expect(
          ticketCubit.validate(livePricePaise: 300000),
          equals('Quantity must be greater than 0'),
        );

        // Quantity 10 @ ₹3,000 = ₹30,000 <= Available ₹10,00,000 -> Valid
        ticketCubit.setQuantity(10);
        expect(ticketCubit.validate(livePricePaise: 300000), isNull);

        // Exceeds available balance
        ticketCubit.setQuantity(500);
        expect(
          ticketCubit.validate(
            livePricePaise: 300000,
          ), // 150,000,000 paise > 100,000,000
          contains('Insufficient wallet balance'),
        );

        ticketCubit.close();
      },
    );

    test(
      'TicketCubit validates sell order inputs against held quantity',
      () async {
        await portfolioCubit.loadPortfolio();
        // Buy 5 shares first
        await portfolioCubit.executeOrder(
          symbol: 'INFY',
          side: OrderSide.buy,
          quantity: 5,
          pricePaise: 180000,
        );

        final ticketCubit = TicketCubit(
          symbol: 'INFY',
          portfolioCubit: portfolioCubit,
          initialSide: OrderSide.sell,
        );

        // Sell 10 shares > 5 held shares -> Invalid
        ticketCubit.setQuantity(10);
        expect(
          ticketCubit.validate(livePricePaise: 180000),
          contains('Cannot sell more than held quantity'),
        );

        // Sell 3 shares <= 5 held shares -> Valid
        ticketCubit.setQuantity(3);
        expect(ticketCubit.validate(livePricePaise: 180000), isNull);

        ticketCubit.close();
      },
    );
  });
}
