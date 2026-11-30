import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/app/main_navigation_screen.dart';
import 'package:trading_app/core/theme/app_theme.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/portfolio/domain/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/presentation/portfolio_cubit.dart';
import 'package:trading_app/features/watchlist/domain/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_cubit.dart';

/// [MyApp] serves as the Root Application Widget for **ApexTrader** adhering to the Single Responsibility Principle (SRP).
/// It handles global theme configuration, localization (l10n), and top-level Dependency Injection (MultiBlocProvider).
class MyApp extends StatefulWidget {
  final MarketFeed marketFeed;
  final FeedSimulationControls feedControls;
  final WatchlistRepository watchlistRepository;
  final PortfolioRepository portfolioRepository;

  const MyApp({
    super.key,
    required this.marketFeed,
    required this.feedControls,
    required this.watchlistRepository,
    required this.portfolioRepository,
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _showPerformanceOverlay = false;

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    // Providers sit ABOVE MaterialApp so every route (modal ticket sheet,
    // confirmation page) can read the feed, repositories and cubits.
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<MarketFeed>.value(value: widget.marketFeed),
        RepositoryProvider<FeedSimulationControls>.value(
          value: widget.feedControls,
        ),
        RepositoryProvider<WatchlistRepository>.value(
          value: widget.watchlistRepository,
        ),
        RepositoryProvider<PortfolioRepository>.value(
          value: widget.portfolioRepository,
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<WatchlistCubit>(
            create: (_) => _started(
              WatchlistCubit(repository: widget.watchlistRepository),
              (c) => c.loadWatchlists(),
            ),
          ),
          BlocProvider<PortfolioCubit>(
            create: (_) => _started(
              PortfolioCubit(repository: widget.portfolioRepository),
              (c) => c.loadPortfolio(),
            ),
          ),
        ],
        child: MaterialApp(
          title: 'ApexTrader',
          debugShowCheckedModeBanner: false,
          showPerformanceOverlay: _showPerformanceOverlay,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          theme: AppTheme.dark(),
          home: MainNavigationScreen(
            showPerformanceOverlay: _showPerformanceOverlay,
            onTogglePerformanceOverlay: (val) {
              setState(() {
                _showPerformanceOverlay = val;
              });
            },
          ),
        ),
      ),
    );
  }
}

/// Creates a cubit and kicks off its initial load without awaiting it
/// (explicitly unawaited: the cubit reports progress via its state).
T _started<T>(T cubit, Future<void> Function(T) load) {
  unawaited(load(cubit));
  return cubit;
}
