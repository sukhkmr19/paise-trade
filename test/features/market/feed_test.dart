import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/features/market/domain/quote.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MockPriceFeed Tests', () {
    late MockPriceFeed feed;

    setUp(() {
      feed = MockPriceFeed(ticksPerSecPerStock: 2, autoStart: false);
    });

    tearDown(() {
      feed.dispose();
    });

    test('Initialization seeds all 10 stock symbols with initial prices', () {
      for (final symbol in AppConstants.symbols) {
        final quote = feed.latest(symbol);
        final expectedSeed = AppConstants.initialSeedPricesPaise[symbol]!;
        expect(quote.symbol, equals(symbol));
        expect(quote.ltpPaise, equals(expectedSeed));
        expect(quote.prevClosePaise, equals(expectedSeed));
        expect(quote.seq, equals(0));
        expect(quote.dir, equals(0));
      }
    });

    test('watch returns ValueListenable for a valid symbol', () {
      final notifier = feed.watch('RELIANCE');
      expect(notifier.value.symbol, equals('RELIANCE'));
      expect(notifier.value.ltpPaise, equals(294535));
    });

    test('Tick generation random walk and snapping to 5-paise steps', () {
      final initialQuote = feed.latest('TCS');
      feed.generateNextTickForSymbol('TCS');

      final pendingQuote = feed.latest('TCS');
      expect(pendingQuote.seq, equals(initialQuote.seq + 1));
      expect(
        pendingQuote.ltpPaise,
        greaterThanOrEqualTo(100),
      ); // Price floor ₹1.00

      // Snapped to 5-paise step
      final change = (pendingQuote.ltpPaise - initialQuote.ltpPaise).abs();
      expect(change % 5, equals(0));

      if (pendingQuote.ltpPaise > initialQuote.ltpPaise) {
        expect(pendingQuote.dir, equals(1));
      } else if (pendingQuote.ltpPaise < initialQuote.ltpPaise) {
        expect(pendingQuote.dir, equals(-1));
      } else {
        expect(pendingQuote.dir, equals(0));
      }
    });

    test('Frame coalescing flush updates watch listener', () {
      final listenerQuotes = <Quote>[];
      feed.watch('INFY').addListener(() {
        listenerQuotes.add(feed.watch('INFY').value);
      });

      feed.generateNextTickForSymbol('INFY');
      expect(listenerQuotes, isEmpty); // Not flushed yet

      feed.flush();
      expect(listenerQuotes.length, equals(1));
      expect(listenerQuotes.first.symbol, equals('INFY'));
    });

    test('ticksPerSecPerStock clamps value between 1 and 20', () {
      feed.ticksPerSecPerStock = 0;
      expect(feed.ticksPerSecPerStock, equals(1));

      feed.ticksPerSecPerStock = 50;
      expect(feed.ticksPerSecPerStock, equals(20));

      feed.ticksPerSecPerStock = 10;
      expect(feed.ticksPerSecPerStock, equals(10));
    });

    test('Pause and Resume lifecycle controls', () {
      expect(feed.isRunning, isFalse);

      feed.start();
      expect(feed.isRunning, isTrue);

      feed.pause();
      expect(feed.isRunning, isFalse);

      feed.start();
      expect(feed.isRunning, isTrue);
    });

    test('updateQuote directly updates notifier', () {
      final customQuote = const Quote(
        symbol: 'SBIN',
        ltpPaise: 85000,
        prevClosePaise: 81230,
        seq: 10,
        dir: 1,
      );

      feed.updateQuote(customQuote);
      expect(feed.latest('SBIN'), equals(customQuote));
      expect(feed.watch('SBIN').value, equals(customQuote));
    });
  });
}
