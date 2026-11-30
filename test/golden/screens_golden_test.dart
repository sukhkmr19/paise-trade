@Tags(['golden'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository_impl.dart';

/// Loads the real Roboto + Material Icons shipped with the Flutter SDK so
/// snapshots show text, not test boxes. Path comes from FLUTTER_ROOT.
Future<void> _loadFonts() async {
  final root =
      Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path;
  final dir = '$root/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) async {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(
        Future.value(ByteData.sublistView(File('$dir/$f').readAsBytesSync())),
      );
    }
    await l.load();
  }

  await load('Roboto', [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
  ]);
  await load('MaterialIcons', ['MaterialIcons-Regular.otf']);
}

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets('screens at ${scale}x text', (tester) async {
      await _loadFonts();
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      // Fixed timestamps so snapshots are deterministic.
      SharedPreferences.setMockInitialValues({
        LocalStore.portfolioKey: jsonEncode({
          'balancePaise': 100000000 - 4860000 - 7600000,
          'holdings': [
            {'symbol': 'TCS', 'quantity': 12, 'totalCostPaise': 4860000},
            {'symbol': 'INFY', 'quantity': 40, 'totalCostPaise': 7600000},
          ],
          'orders': [
            {
              'id': '2',
              'symbol': 'INFY',
              'side': 'buy',
              'quantity': 40,
              'pricePaise': 190000,
              'timestamp': '2026-11-30T10:15:00.000',
            },
            {
              'id': '1',
              'symbol': 'TCS',
              'side': 'buy',
              'quantity': 12,
              'pricePaise': 405000,
              'timestamp': '2026-11-30T09:30:00.000',
            },
          ],
        }),
      });
      final store = LocalStore(prefs: await SharedPreferences.getInstance());
      final repo = PortfolioRepositoryImpl(localStore: store);
      final feed = PriceFeed.custom();
      addTearDown(feed.dispose);
      const moves = {
        'RELIANCE': 3110,
        'TCS': -5420,
        'INFY': -2210,
        'SBIN': 1415,
      };
      for (final e in moves.entries) {
        final q = feed.latest(e.key);
        feed.updateQuote(
          Quote(
            symbol: e.key,
            ltpPaise: q.ltpPaise + e.value,
            prevClosePaise: q.prevClosePaise,
            seq: 1,
            dir: e.value.sign,
            highPaise: q.ltpPaise + e.value.abs() + 900,
            lowPaise: q.ltpPaise - e.value.abs() - 700,
          ),
        );
      }
      await tester.pumpWidget(
        MyApp(
          marketFeed: feed,
          feedControls: feed,
          watchlistRepository: WatchlistRepositoryImpl(localStore: store),
          portfolioRepository: repo,
        ),
      );
      Future<void> snap(String name) async {
        await tester.pumpAndSettle();
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/${name}_${scale}x.png'),
        );
      }

      await snap('market');
      for (final (tab, name) in [
        ('Watchlist', 'watchlist'),
        ('Portfolio', 'holdings'),
        ('Orders', 'orders'),
      ]) {
        await tester.tap(find.text(tab).last);
        await snap(name);
      }
      await tester.tap(find.text('Portfolio').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('TCS').first);
      await snap('ticket');
    });
  }
}
