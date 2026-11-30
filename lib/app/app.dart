import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/app/main_navigation_screen.dart';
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
  final Locale? initialLocale;

  const MyApp({
    super.key,
    required this.marketFeed,
    required this.feedControls,
    required this.watchlistRepository,
    required this.portfolioRepository,
    this.initialLocale,
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  bool _showPerformanceOverlay = false;
  late Locale _currentLocale;

  @override
  void initState() {
    super.initState();
    _currentLocale = widget.initialLocale ?? const Locale('en', 'IN');
  }

  void _changeLocale(Locale newLocale) {
    setState(() {
      _currentLocale = newLocale;
    });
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
            create: (_) =>
                WatchlistCubit(repository: widget.watchlistRepository)
                  ..loadWatchlists(),
          ),
          BlocProvider<PortfolioCubit>(
            create: (_) =>
                PortfolioCubit(repository: widget.portfolioRepository)
                  ..loadPortfolio(),
          ),
        ],
        child: MaterialApp(
          title: 'ApexTrader',
          debugShowCheckedModeBanner: false,
          showPerformanceOverlay: _showPerformanceOverlay,
          locale: _currentLocale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF0F6E56),
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
            scaffoldBackgroundColor: const Color(0xFF161614),
            cardTheme: const CardThemeData(
              color: Color(0xFF1F1F1C),
              elevation: 0,
            ),
          ),
          home: MainNavigationScreen(
            currentLocale: _currentLocale,
            onLocaleChanged: _changeLocale,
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
