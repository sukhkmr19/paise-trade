import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/constants.dart';

/// Thin, versioned JSON store over SharedPreferences.
///
/// * One key per aggregate: watchlists, and the whole portfolio
///   (wallet + holdings + orders) under ONE key, so a single write either
///   lands completely or not at all.
/// * Single source of truth: data is read from exactly where it is written.
/// * Corrupt or unknown data never crashes the app; it falls back to defaults.
class LocalStore {
  static const String watchlistsKey = 'v1_watchlists';
  static const String portfolioKey = 'v1_portfolio';

  final SharedPreferences prefs;

  LocalStore({required this.prefs});

  static Future<LocalStore> create({SharedPreferences? prefs}) async =>
      LocalStore(prefs: prefs ?? await SharedPreferences.getInstance());

  Future<bool> saveWatchLists(Map<String, dynamic> data) =>
      _write(watchlistsKey, data);

  Future<Map<String, dynamic>> loadWatchlists({
    Map<String, dynamic>? fallback,
  }) async =>
      _read(watchlistsKey) ??
      fallback ??
      {
        'Watchlist 1': ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ICICIBANK'],
      };

  Future<bool> savePortfolio(Map<String, dynamic> data) =>
      _write(portfolioKey, data);

  Future<Map<String, dynamic>> loadPortfolio({
    Map<String, dynamic>? fallback,
  }) async =>
      _read(portfolioKey) ??
      fallback ??
      {
        'balancePaise': AppConstants.startingWalletBalancePaise,
        'holdings': <Map<String, dynamic>>[],
        'orders': <Map<String, dynamic>>[],
      };

  Future<void> clearAll() async {
    await prefs.remove(watchlistsKey);
    await prefs.remove(portfolioKey);
  }

  Future<bool> _write(String key, Map<String, dynamic> data) async {
    try {
      return await prefs.setString(key, jsonEncode(data));
    } catch (_) {
      return false;
    }
  }

  Map<String, dynamic>? _read(String key) {
    try {
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null; // corrupt data -> caller falls back to defaults
    }
  }
}
