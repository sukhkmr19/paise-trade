import 'package:material_ui/material_ui.dart';
import 'package:paise_trade/app/app.dart';
import 'package:paise_trade/features/market/data/mock_price_feed.dart';
import 'package:paise_trade/core/storage/local_store.dart';
import 'package:paise_trade/features/portfolio/data/portfolio_repository_impl.dart';
import 'package:paise_trade/features/watchlist/data/watchlist_repository_impl.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final feed = MockPriceFeed(autoStart: true);

  final localStore = await LocalStore.create();

  final watchlistRepository = WatchlistRepositoryImpl(localStore: localStore);
  final portfolioRepository = PortfolioRepositoryImpl(localStore: localStore);

  runApp(
    MyApp(
      marketFeed: feed,
      feedControls: feed,
      watchlistRepository: watchlistRepository,
      portfolioRepository: portfolioRepository,
    ),
  );
}
