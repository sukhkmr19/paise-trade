import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/constants.dart';
import 'package:trading_app/core/logging/error_reporter.dart';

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
  final ErrorReporter reporter;

  LocalStore({required this.prefs, this.reporter = const LogErrorReporter()});

  static Future<LocalStore> create({
    SharedPreferences? prefs,
    ErrorReporter reporter = const LogErrorReporter(),
  }) async => LocalStore(
    prefs: prefs ?? await SharedPreferences.getInstance(),
    reporter: reporter,
  );

  Future<bool> saveWatchlists(Map<String, dynamic> data) =>
      _write(watchlistsKey, data);

  Future<Map<String, dynamic>> loadWatchlists({
    Map<String, dynamic>? fallback,
  }) async =>
      // Defaults are owned by the repository; storage just reports "none".
      _read(watchlistsKey) ?? fallback ?? const {};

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
    } catch (e, st) {
      reporter.report(e, st, context: 'LocalStore: write failed for $key');
      return false;
    }
  }

  Map<String, dynamic>? _read(String key) {
    try {
      final raw = prefs.getString(key);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      throw FormatException('Expected a JSON object', raw);
    } catch (e, st) {
      // Corrupt data: report it, then let the caller fall back to defaults.
      reporter.report(e, st, context: 'LocalStore: unreadable $key');
      return null;
    }
  }
}
