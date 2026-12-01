import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/features/market/presentation/market_page.dart';
import 'package:trading_app/features/portfolio/presentation/holdings_page.dart';
import 'package:trading_app/features/portfolio/presentation/orders_page.dart';
import 'package:trading_app/features/trading/presentation/buy_sell_ticket_page.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_page.dart';

/// [MainNavigationScreen] handles bottom tab navigation and lazy tab mounting.
/// Adheres to the Single Responsibility Principle (SRP) by isolating navigation concerns.
///
/// **Lazy Tab Mounting Pattern**:
/// Prevents eager initialization of all 4 tabs on app launch. Tabs are mounted on-demand
/// when selected for the first time (`_activatedTabs` set), eliminating memory overhead
/// and unneeded widget calculations for inactive tabs.
class MainNavigationScreen extends StatefulWidget {
  final bool showPerformanceOverlay;
  final ValueChanged<bool> onTogglePerformanceOverlay;

  const MainNavigationScreen({
    super.key,
    required this.showPerformanceOverlay,
    required this.onTogglePerformanceOverlay,
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;

  /// Tracks tab indices that have been visited at least once.
  /// Unvisited tabs render a lightweight [SizedBox.shrink] placeholder,
  /// preventing eager widget mounting and memory waste on app launch.
  final Set<int> _activatedTabs = {0};

  void _openBuySellTicket(String symbol) {
    unawaited(BuySellTicketPage.showAsModalSheet(context, symbol: symbol));
  }

  void _onTabSelected(int index) {
    if (index != _selectedIndex) {
      setState(() {
        _selectedIndex = index;
        _activatedTabs.add(index);
      });
    }
  }

  Widget _buildLazyTabChild(int index) {
    if (!_activatedTabs.contains(index)) {
      return const SizedBox.shrink();
    }

    switch (index) {
      case 0:
        return MarketPage(
          showPerformanceOverlay: widget.showPerformanceOverlay,
          onTogglePerformanceOverlay: widget.onTogglePerformanceOverlay,
          onStockSelected: _openBuySellTicket,
        );
      case 1:
        return WatchlistPage(onTapStock: _openBuySellTicket);
      case 2:
        return const HoldingsPage();
      case 3:
        return const OrdersPage();
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      // All text fields live in modal sheets/dialogs; avoid re-laying out all
      // 4 IndexedStack tabs on every frame of Android's IME animation.
      resizeToAvoidBottomInset: false,
      body: IndexedStack(
        index: _selectedIndex,
        children: List.generate(
          4,
          // Hidden tabs stop animating (flash tickers) while off-screen.
          (index) => TickerMode(
            enabled: index == _selectedIndex,
            child: _buildLazyTabChild(index),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onTabSelected,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.candlestick_chart_outlined),
            selectedIcon: const Icon(Icons.candlestick_chart),
            label: l10n.market,
          ),
          NavigationDestination(
            icon: const Icon(Icons.star_outline),
            selectedIcon: const Icon(Icons.star),
            label: l10n.watchlist,
          ),
          NavigationDestination(
            icon: const Icon(Icons.pie_chart_outline),
            selectedIcon: const Icon(Icons.pie_chart),
            label: l10n.portfolio,
          ),
          NavigationDestination(
            icon: const Icon(Icons.receipt_long_outlined),
            selectedIcon: const Icon(Icons.receipt_long),
            label: l10n.orders,
          ),
        ],
      ),
    );
  }
}
