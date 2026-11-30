import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository_impl.dart';

void main() {
  Future<WatchlistRepositoryImpl> repo([Map<String, Object>? prefs]) async {
    SharedPreferences.setMockInitialValues(prefs ?? {});
    return WatchlistRepositoryImpl(
      localStore: LocalStore(prefs: await SharedPreferences.getInstance()),
    );
  }

  test('#12 concurrent edits are serialised (no lost update)', () async {
    final r = await repo();
    final id = (await r.getWatchlists()).first.id;
    await Future.wait([
      r.addStock(id, 'ITC'),
      r.addStock(id, 'LT'),
      r.addStock(id, 'SBIN'),
    ]);
    final syms = (await r.getWatchlists()).first.symbols;
    expect(syms, containsAll(['ITC', 'LT', 'SBIN']));
    // and on disk (fresh repository on the same prefs)
    final fresh = WatchlistRepositoryImpl(
      localStore: LocalStore(prefs: await SharedPreferences.getInstance()),
    );
    expect(
      (await fresh.getWatchlists()).first.symbols,
      containsAll(['ITC', 'LT', 'SBIN']),
    );
  });

  test('#15 watchlists created in the same instant get unique ids', () async {
    final r = await repo();
    await Future.wait([r.addWatchlist('A'), r.addWatchlist('B')]);
    final ids = (await r.getWatchlists()).map((w) => w.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  test('#41 one corrupt stored watchlist does not lose the others', () async {
    final r = await repo({
      LocalStore.watchlistsKey: jsonEncode({
        'watchlists': [
          {
            'id': 'w1',
            'name': 'Good',
            'symbols': ['TCS'],
          },
          'garbage',
          42,
        ],
      }),
    });
    final lists = await r.getWatchlists();
    expect(lists.map((w) => w.name), ['Good']);
  });

  test('#45 empty storage yields the repository defaults', () async {
    final r = await repo();
    expect((await r.getWatchlists()).first.name, 'Main Watchlist');
  });
}
