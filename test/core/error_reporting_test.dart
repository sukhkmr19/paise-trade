import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/logging/error_reporter.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository_impl.dart';

class RecordingReporter implements ErrorReporter {
  final contexts = <String>[];
  @override
  void report(Object error, StackTrace stack, {required String context}) =>
      contexts.add(context);
}

void main() {
  Future<(LocalStore, RecordingReporter)> store(Map<String, Object> v) async {
    SharedPreferences.setMockInitialValues(v);
    final r = RecordingReporter();
    return (
      LocalStore(prefs: await SharedPreferences.getInstance(), reporter: r),
      r,
    );
  }

  test('unreadable storage is reported, then defaults are used', () async {
    final (s, r) = await store({LocalStore.portfolioKey: '{not json'});
    final wallet = (await PortfolioRepositoryImpl(
      localStore: s,
    ).getSnapshot()).wallet;
    expect(wallet.balancePaise, 100000000);
    expect(r.contexts, contains('LocalStore: unreadable v1_portfolio'));
  });

  test('skipped corrupt records are reported (not silently dropped)', () async {
    final (s, r) = await store({
      LocalStore.portfolioKey: jsonEncode({
        'balancePaise': 1,
        'holdings': [
          {'symbol': 'TCS', 'quantity': 'x'},
        ],
        'orders': [
          {'id': '1', 'side': 'weird'},
        ],
      }),
      LocalStore.watchlistsKey: jsonEncode({
        'watchlists': [
          {'id': 'w', 'name': 'ok', 'symbols': <String>[]},
          {'id': 3, 'name': 4},
        ],
      }),
    });
    await PortfolioRepositoryImpl(localStore: s).getSnapshot();
    await WatchlistRepositoryImpl(localStore: s).getWatchlists();
    expect(
      r.contexts,
      containsAll([
        'Skipped corrupt holding',
        'Skipped corrupt order',
        'Skipped corrupt watchlist',
      ]),
    );
  });

  test('a healthy store reports nothing', () async {
    final (s, r) = await store({});
    await PortfolioRepositoryImpl(localStore: s).getSnapshot();
    await WatchlistRepositoryImpl(localStore: s).getWatchlists();
    expect(r.contexts, isEmpty);
  });
}
