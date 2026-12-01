import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:trading_app/features/portfolio/domain/order.dart';
import 'package:trading_app/features/portfolio/presentation/portfolio_cubit.dart';
import 'package:trading_app/features/trading/domain/order_validator.dart';
import 'package:trading_app/features/trading/presentation/ticket_cubit.dart';

void main() {
  late PriceFeed feed;
  late PortfolioRepositoryImpl repo;
  late PortfolioCubit portfolio;
  late TicketCubit ticket;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    repo = PortfolioRepositoryImpl(
      localStore: LocalStore(prefs: await SharedPreferences.getInstance()),
    );
    portfolio = PortfolioCubit(repository: repo);
    await portfolio.loadPortfolio();
    feed = PriceFeed();
    ticket = TicketCubit(symbol: 'TCS', feed: feed, portfolio: portfolio);
  });

  tearDown(() async {
    await ticket.close();
    await portfolio.close();
    feed.dispose();
  });

  test('starts as a valid 1-share buy with derived order value', () {
    final s = ticket.state;
    expect(s.side, OrderSide.buy);
    expect(s.quantity, 1);
    expect(s.orderValuePaise, feed.latest('TCS').ltpPaise);
    expect(s.issue, isNull);
    expect(s.canSubmit, isTrue);
  });

  test('empty and zero quantity are invalid', () {
    ticket.quantityChanged('');
    expect(ticket.state.issue, isA<EmptyQuantity>());
    ticket.quantityChanged('0');
    expect(ticket.state.rejection, isA<InvalidQuantity>());
    expect(ticket.state.hasQtyInputError, isTrue);
    expect(ticket.state.canSubmit, isFalse);
  });

  test('stepper never goes below 1 and increments', () {
    ticket.decrement();
    expect(ticket.state.quantity, 1);
    ticket.increment();
    expect(ticket.state.quantity, 2);
  });

  test('max quantity: cash / ltp when buying, held qty when selling', () {
    final ltp = feed.latest('TCS').ltpPaise;
    final cash = portfolio.state.wallet.balancePaise;
    expect(ticket.state.maxQuantity, cash ~/ ltp);
    ticket.setMax();
    expect(ticket.state.quantity, cash ~/ ltp);
    ticket.selectSide(OrderSide.sell);
    expect(ticket.state.maxQuantity, 0);
  });

  test('price ticks update the derived order value', () {
    ticket.quantityChanged('10');
    feed.updateQuote(
      feed.latest('TCS').copyWith(ltpPaise: 400000, seq: 3, dir: -1),
    );
    expect(ticket.state.orderValuePaise, 4000000);
  });

  test('submit success places one order and emits OrderPlaced', () async {
    final outcome = await ticket.submit();
    expect(outcome, isA<OrderPlaced>());
    expect(ticket.state.outcome, isA<OrderPlaced>());
    expect(ticket.state.submitted, isTrue);
    expect((await repo.getOrders()).length, 1);
    expect(ticket.state.heldQuantity, 1);
  });

  test('a second submit while one is in flight is ignored', () async {
    ticket.quantityChanged('2');
    final first = ticket.submit();
    final second = ticket.submit();
    expect(await second, isNull);
    expect(await first, isA<OrderPlaced>());
    await ticket.submit(); // after success: still ignored
    final orders = await repo.getOrders();
    expect(orders.length, 1);
    expect(orders.single.quantity, 2);
  });

  test('insufficient balance is rejected without placing an order', () async {
    final ltp = feed.latest('TCS').ltpPaise;
    ticket.setQuantity(portfolio.state.wallet.balancePaise ~/ ltp + 1);
    expect(ticket.state.rejection, isA<InsufficientBalance>());
    final outcome = await ticket.submit();
    expect(outcome, isA<SubmitBlocked>());
    expect(
      ((outcome! as SubmitBlocked).issue as Rejected).rejection,
      isA<InsufficientBalance>(),
    );
    expect(await repo.getOrders(), isEmpty);
    expect(ticket.state.isSubmitting, isFalse);
  });

  test('selling more than held is rejected', () async {
    await portfolio.executeOrder(
      symbol: 'TCS',
      side: OrderSide.buy,
      quantity: 2,
      pricePaise: feed.latest('TCS').ltpPaise,
    );
    await Future<void>.delayed(Duration.zero);
    ticket
      ..selectSide(OrderSide.sell)
      ..quantityChanged('3');
    expect(ticket.state.heldQuantity, 2);
    expect(ticket.state.rejection, isA<InsufficientHolding>());
    final outcome = await ticket.submit();
    expect(outcome, isA<SubmitBlocked>());
    expect((await repo.getOrders()).length, 1); // only the setup buy
  });

  test('orders are blocked while the feed is not live', () async {
    feed.simulateDisconnect();
    expect(ticket.state.issue, isA<WaitingForPrices>());
    final outcome = await ticket.submit();
    expect((outcome! as SubmitBlocked).issue, isA<WaitingForPrices>());
    expect(await repo.getOrders(), isEmpty);
  });
}
