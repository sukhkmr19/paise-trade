import 'package:material_ui/material_ui.dart';
import 'package:trading_app/app.dart';
import 'package:trading_app/data/feed/price_feed.dart';
import 'package:trading_app/data/storage/local_store.dart';
import 'package:trading_app/features/portfolio/data/portfolio_repository.dart';
import 'package:trading_app/features/watchlist/data/watchlist_repository.dart';

/// App Entrypoint adhering strictly to the Single Responsibility Principle (SRP).
///
/// **Responsibility**: Bootstrapping Flutter bindings, initializing local storage,
/// starting the real-time mock price feed engine, injecting repository dependencies,
/// and launching the root application widget [MyApp].
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize and start the real-time local price feed engine
  PriceFeed.instance.start();

  // Initialize local persistent storage (SharedPreferences + FlutterSecureStorage)
  final localStore = await LocalStore.create();

  // Instantiates data repositories (Data Layer)
  final watchlistRepository = WatchlistRepositoryImpl(localStore: localStore);
  final portfolioRepository = PortfolioRepositoryImpl(localStore: localStore);

  // Launch Root App Widget (Presentation Layer)
  runApp(MyApp(
    watchlistRepository: watchlistRepository,
    portfolioRepository: portfolioRepository,
  ));
}
