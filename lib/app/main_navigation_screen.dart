import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:paise_trade/core/theme/app_colors.dart';
import 'package:paise_trade/features/market/presentation/market_page.dart';
import 'package:paise_trade/features/portfolio/presentation/holdings_page.dart';
import 'package:paise_trade/features/portfolio/presentation/orders_page.dart';
import 'package:paise_trade/features/profile/presentation/profile_page.dart';
import 'package:paise_trade/features/trading/presentation/buy_sell_ticket_page.dart';
import 'package:paise_trade/features/watchlist/presentation/watchlist_page.dart';

/// Bottom navigation. A tab is built the first time it is opened, and hidden
/// tabs have tickers disabled.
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

  void _openProfile() {
    unawaited(
      ProfilePage.open(
        context,
        showPerformanceOverlay: widget.showPerformanceOverlay,
        onTogglePerformanceOverlay: widget.onTogglePerformanceOverlay,
      ),
    );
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
          onOpenProfile: _openProfile,
        );
      case 1:
        return WatchlistPage(
          onTapStock: _openBuySellTicket,
          onOpenProfile: _openProfile,
        );
      case 2:
        return HoldingsPage(onOpenProfile: _openProfile);
      case 3:
        return OrdersPage(onOpenProfile: _openProfile);
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    // Pause background tab tickers and flash animations whenever a modal sheet
    // or pushed route covers the navigation shell.
    final isRouteCurrent = ModalRoute.isCurrentOf(context) ?? true;

    return Scaffold(
      // All text fields live in modal sheets/dialogs; avoid re-laying out all
      // 4 IndexedStack tabs on every frame of Android's IME animation.
      resizeToAvoidBottomInset: false,
      body: IndexedStack(
        index: _selectedIndex,
        children: List.generate(
          4,
          // Hidden or covered tabs stop animating (flash tickers) off-screen.
          (index) => TickerMode(
            enabled: isRouteCurrent && index == _selectedIndex,
            child: _buildLazyTabChild(index),
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _onTabSelected,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.candlestick_chart_outlined),
              selectedIcon: const Icon(Icons.candlestick_chart),
              label: l10n.market,
            ),
            NavigationDestination(
              icon: const Icon(Icons.bookmark_border),
              selectedIcon: const Icon(Icons.bookmark),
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
      ),
    );
  }
}
