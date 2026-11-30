import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app/app.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/core/storage/local_store.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository_impl.dart';

/// App Entrypoint adhering strictly to the Single Responsibility Principle (SRP).
///
/// **Responsibility**: Bootstrapping Flutter bindings, initializing local storage,
/// starting the real-time mock price feed engine, injecting repository dependencies,
/// and launching the root application widget [MyApp].
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize and start the real-time local price feed engine
  // Optional: `--dart-define=TICKS_PER_SEC=20` to start in stress mode.
  const ticks = int.fromEnvironment('TICKS_PER_SEC', defaultValue: 2);
  final feed = PriceFeed(ticksPerSecPerStock: ticks, autoStart: true);

  // Initialize local persistent storage (SharedPreferences)
  final localStore = await LocalStore.create();

  // Instantiates data repositories (Data Layer)
  final watchlistRepository = WatchlistRepositoryImpl(localStore: localStore);
  final portfolioRepository = PortfolioRepositoryImpl(localStore: localStore);

  // Launch Root App Widget (Presentation Layer)
  runApp(
    MyApp(
      marketFeed: feed,
      feedControls: feed,
      watchlistRepository: watchlistRepository,
      portfolioRepository: portfolioRepository,
    ),
  );
}
