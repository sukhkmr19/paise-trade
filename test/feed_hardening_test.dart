import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/features/market/data/random_walk.dart';
import 'package:trading_app/features/market/domain/quote.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('#1 timer callbacks stay at 20/s regardless of tick rate', (
    tester,
  ) async {
    final feed = PriceFeed.custom(ticksPerSecPerStock: 20, autoStart: true);
    await tester.pump(const Duration(seconds: 1));
    expect(feed.timerFires, 20);
    // 10 symbols x 20 ticks/s = 200 ticks in one second (+/- rounding)
    expect(feed.ticksGenerated, inInclusiveRange(195, 200));
    feed.dispose();
  });

  testWidgets('#5 no frame is requested when nobody watches the symbol', (
    tester,
  ) async {
    final feed = PriceFeed.custom();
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

  test('#4 flush publishes only the latest tick per symbol, maps reused', () {
    final feed = PriceFeed.custom();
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

  test('#36 unknown symbol does not throw; quote is marked unavailable', () {
    final feed = PriceFeed.custom();
    expect(() => feed.watch('DELISTED'), returnsNormally);
    final q = feed.latest('DELISTED');
    expect(q.isAvailable, isFalse);
    expect(q.ltpPaise, 0);
    feed.dispose();
  });

  test('#50 disposing the singleton lets a fresh instance be created', () {
    final a = PriceFeed.instance..pause();
    a.dispose();
    final b = PriceFeed.instance..pause();
    expect(identical(a, b), isFalse);
    expect(b.latest('TCS').isAvailable, isTrue);
  });

  group('#52 RandomWalk (pure price model)', () {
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

  testWidgets('#80 feed pauses in background and resumes in foreground', (
    tester,
  ) async {
    final feed = PriceFeed.custom(autoStart: true);
    addTearDown(feed.dispose);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(feed.isRunning, isFalse);
    final before = feed.ticksGenerated;
    await tester.pump(const Duration(seconds: 1));
    expect(feed.ticksGenerated, before, reason: 'no ticks while backgrounded');

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(feed.isRunning, isTrue);
    await tester.pump(const Duration(milliseconds: 200));
    expect(feed.ticksGenerated, greaterThan(before));
  });
}
