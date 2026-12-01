import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/features/market/data/random_walk.dart';
import 'package:trading_app/features/market/domain/quote.dart';

/// Total ticks generated so far (every tick bumps its quote's seq).
int ticksSoFar(MockPriceFeed feed) =>
    AppConstants.symbols.fold(0, (sum, s) => sum + feed.latest(s).seq);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('generates the configured tick rate', (tester) async {
    final feed = MockPriceFeed(ticksPerSecPerStock: 20, autoStart: true);
    await tester.pump(const Duration(seconds: 1));
    // 10 symbols x 20 ticks/s = 200 ticks in one second (+/- rounding)
    expect(ticksSoFar(feed), inInclusiveRange(195, 200));
    feed.dispose();
  });

  testWidgets('no frame is requested when nobody watches the symbol', (
    tester,
  ) async {
    final feed = MockPriceFeed();
    feed.generateNextTickForSymbol('TCS');
    expect(SchedulerBinding.instance.transientCallbackCount, 0);
    expect(feed.watch('TCS').value.seq, 1, reason: 'published immediately');

    void l() {}
    feed.watch('INFY').addListener(l);
    feed.generateNextTickForSymbol('INFY');
    expect(SchedulerBinding.instance.transientCallbackCount, 1);
    await tester.pump();
    expect(feed.watch('INFY').value.seq, 1);
    feed.watch('INFY').removeListener(l);
    feed.dispose();
  });

  test('flush publishes only the latest tick per symbol, maps reused', () {
    final feed = MockPriceFeed();
    final seen = <int>[];
    void l() => seen.add(feed.watch('ITC').value.seq);
    feed.watch('ITC').addListener(l);
    for (var i = 0; i < 50; i++) {
      feed.generateNextTickForSymbol('ITC');
    }
    feed.flush();
    expect(seen, [50], reason: '50 ticks -> 1 notification');
    for (var i = 0; i < 3; i++) {
      feed.generateNextTickForSymbol('ITC');
    }
    feed.flush();
    expect(seen, [50, 53]);
    feed.watch('ITC').removeListener(l);
    feed.dispose();
  });

  test('unknown symbol does not throw; quote is marked unavailable', () {
    final feed = MockPriceFeed();
    expect(() => feed.watch('DELISTED'), returnsNormally);
    final q = feed.latest('DELISTED');
    expect(q.isAvailable, isFalse);
    expect(q.ltpPaise, 0);
    feed.dispose();
  });

  test('dispose stops the generator and releases quotes', () {
    final feed = MockPriceFeed(autoStart: true);
    expect(feed.isRunning, isTrue);
    feed.dispose();
    expect(feed.isRunning, isFalse);
  });

  group('RandomWalk (pure price model)', () {
    test('moves in 5-paise steps, tracks high/low, never below Rs 1', () {
      final walk = RandomWalk(Random(7));
      var q = const Quote(
        symbol: 'X',
        ltpPaise: 150,
        prevClosePaise: 150,
        seq: 0,
      );
      for (var i = 0; i < 2000; i++) {
        final n = walk.next(q);
        expect((n.ltpPaise - q.ltpPaise) % 5, 0);
        expect(n.ltpPaise, greaterThanOrEqualTo(100));
        expect(n.effectiveHigh, greaterThanOrEqualTo(n.ltpPaise));
        expect(n.effectiveLow, lessThanOrEqualTo(n.ltpPaise));
        expect(n.dir, n.ltpPaise.compareTo(q.ltpPaise));
        q = n;
      }
    });

    test('is deterministic for a seed', () {
      final a = RandomWalk(Random(1)), b = RandomWalk(Random(1));
      var qa = const Quote(
        symbol: 'X',
        ltpPaise: 100000,
        prevClosePaise: 100000,
        seq: 0,
      );
      var qb = qa;
      for (var i = 0; i < 100; i++) {
        qa = a.next(qa);
        qb = b.next(qb);
      }
      expect(qa, qb);
    });

    test('picks only known symbols', () {
      final walk = RandomWalk(Random(3));
      for (var i = 0; i < 100; i++) {
        expect(AppConstants.symbols, contains(walk.pick(AppConstants.symbols)));
      }
    });
  });

  testWidgets('feed pauses in background and resumes in foreground', (
    tester,
  ) async {
    final feed = MockPriceFeed(autoStart: true);
    addTearDown(feed.dispose);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(feed.isRunning, isFalse);
    final before = ticksSoFar(feed);
    await tester.pump(const Duration(seconds: 1));
    expect(ticksSoFar(feed), before, reason: 'no ticks while backgrounded');

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(feed.isRunning, isTrue);
    await tester.pump(const Duration(milliseconds: 200));
    expect(ticksSoFar(feed), greaterThan(before));
  });

  testWidgets('distributes ticks smoothly without single-stock starvation', (
    tester,
  ) async {
    final feed = MockPriceFeed(
      ticksPerSecPerStock: 2,
      random: Random(42),
      autoStart: true,
    );
    addTearDown(feed.dispose);

    final lastTickStep = <String, int>{};
    var maxGapSteps = 0;
    var minGapSteps = 1 << 20;
    var step = 0;
    for (final s in AppConstants.symbols) {
      feed.watch(s).addListener(() {
        final prev = lastTickStep[s];
        if (prev != null) {
          final gap = step - prev;
          if (gap > maxGapSteps) maxGapSteps = gap;
          if (gap < minGapSteps) minGapSteps = gap;
        }
        lastTickStep[s] = step;
      });
    }

    // Step through 10 seconds (200 cadences = 20 rounds across 10 stocks).
    for (var i = 0; i < 200; i++) {
      step = i;
      await tester.pump(MockPriceFeed.cadence);
    }

    for (final s in AppConstants.symbols) {
      expect(feed.latest(s).seq, inInclusiveRange(19, 21));
    }
    expect(minGapSteps, greaterThanOrEqualTo(4)); // never bursts back-to-back
    expect(maxGapSteps, lessThanOrEqualTo(19)); // strict < 1s bound at 2/s
  });
}
