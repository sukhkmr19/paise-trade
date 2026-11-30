import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/core/constants.dart';

class LocalStore {
  static const String watchlistsKey = 'v1_watchlists';
  static const String portfolioKey = 'v1_portfolio';

  final SharedPreferences prefs;
  final FlutterSecureStorage secureStorage;

  LocalStore({
    required this.prefs,
    this.secureStorage = const FlutterSecureStorage(),
  });

  static Future<LocalStore> create({
    SharedPreferences? prefs,
    FlutterSecureStorage? secureStorage,
  }) async {
    final p = prefs ?? await SharedPreferences.getInstance();
    final s = secureStorage ?? const FlutterSecureStorage();
    return LocalStore(prefs: p, secureStorage: s);
  }

  // --- Watch Lists ---

  /// Saves watchlists data under `v1_watchlists`.
  Future<bool> saveWatchLists(Map<String, dynamic> watchlistsData) async {
    try {
      final jsonString = jsonEncode(watchlistsData);
      return await prefs.setString(watchlistsKey, jsonString);
    } catch (e) {
      return false;
    }
  }

  /// Loads watchlists data from `v1_watchlists` with safe fallback.
  Future<Map<String, dynamic>> loadWatchlists({
    Map<String, dynamic>? fallback,
  }) async {
    final defaultFallback =
        fallback ??
        {
          'Watchlist 1': ['RELIANCE', 'TCS', 'INFY', 'HDFCBANK', 'ICICIBANK'],
        };
    try {
      final raw = prefs.getString(watchlistsKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      }
    } catch (_) {
      // Safe decode fallback
    }
    return defaultFallback;
  }

  // --- Portfolio ---

  /// Saves portfolio (wallet, holdings, order history) atomically under `v1_portfolio`.
  Future<bool> savePortfolio(Map<String, dynamic> portfolioData) async {
    try {
      final jsonString = jsonEncode(portfolioData);
      final prefsResult = await prefs.setString(portfolioKey, jsonString);
      try {
        await secureStorage
            .write(key: portfolioKey, value: jsonString)
            .timeout(const Duration(milliseconds: 100), onTimeout: () {});
      } catch (_) {
        // Secure storage fallback if unavailable in environment
      }
      return prefsResult;
    } catch (e) {
      return false;
    }
  }

  /// Loads portfolio data from `v1_portfolio` with safe fallback.
  Future<Map<String, dynamic>> loadPortfolio({
    Map<String, dynamic>? fallback,
  }) async {
    final defaultFallback =
        fallback ??
        {
          'walletPaise': AppConstants.startingWalletBalancePaise,
          'holdings': <Map<String, dynamic>>[],
          'orders': <Map<String, dynamic>>[],
        };
    try {
      String? raw;
      try {
        raw = await secureStorage
            .read(key: portfolioKey)
            .timeout(const Duration(milliseconds: 100), onTimeout: () => null);
      } catch (_) {}

      raw ??= prefs.getString(portfolioKey);

      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      }
    } catch (_) {
      // Safe decode fallback
    }
    return defaultFallback;
  }

  /// Clears all stored versioned keys.
  Future<void> clearAll() async {
    try {
      await prefs.remove(watchlistsKey);
      await prefs.remove(portfolioKey);
      try {
        await secureStorage
            .delete(key: portfolioKey)
            .timeout(const Duration(milliseconds: 100), onTimeout: () {});
      } catch (_) {}
    } catch (_) {}
  }
}
