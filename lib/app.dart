import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:trading_app/core/l10n/app_localizations.dart';
import 'package:trading_app/features/navigation/presentation/main_navigation_screen.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository.dart';
import 'package:trading_app/features/portfolio/presentation/portfolio_cubits.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository.dart';
import 'package:trading_app/features/watchlist/presentation/watchlist_cubit.dart';

/// [MyApp] serves as the Root Application Widget for **ApexTrader** adhering to the Single Responsibility Principle (SRP).
/// It handles global theme configuration, localization (l10n), and top-level Dependency Injection (MultiBlocProvider).
class MyApp extends StatefulWidget {
  final WatchlistRepository watchlistRepository;
  final PortfolioRepository portfolioRepository;
  final Locale? initialLocale;

  const MyApp({
    super.key,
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
    return MaterialApp(
      title: 'ApexTrader',
      debugShowCheckedModeBanner: false,
      showPerformanceOverlay: _showPerformanceOverlay,
      locale: _currentLocale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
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
      home: MultiBlocProvider(
        providers: [
          BlocProvider<WatchlistCubit>(
            create: (_) => WatchlistCubit(repository: widget.watchlistRepository)
              ..loadWatchlists(),
          ),
          BlocProvider<PortfolioCubit>(
            create: (_) => PortfolioCubit(repository: widget.portfolioRepository)
              ..loadPortfolio(),
          ),
        ],
        child: MainNavigationScreen(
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
    );
  }
}
