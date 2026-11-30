// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'ApexTrader';

  @override
  String get market => 'Market';

  @override
  String get watchlist => 'Watchlist';

  @override
  String get watchlists => 'Watchlists';

  @override
  String get portfolio => 'Portfolio';

  @override
  String get orders => 'Orders';

  @override
  String get live => 'Live';

  @override
  String get add => 'Add';

  @override
  String get addStocks => 'Add Stocks';

  @override
  String get create => 'Create';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get remove => 'Remove';

  @override
  String get newList => 'New List';

  @override
  String get done => 'Done';

  @override
  String get createWatchlist => 'Create Watchlist';

  @override
  String get renameWatchlist => 'Rename Watchlist';

  @override
  String get deleteWatchlist => 'Delete Watchlist';

  @override
  String get emptyWatchlist => 'Watchlist is empty. Tap \"+\" to add stocks.';

  @override
  String get noActiveWatchlist => 'No active watchlist found';

  @override
  String get watchlistNameEmpty => 'Watchlist name cannot be empty';

  @override
  String get watchlistNameExists => 'Watchlist with this name already exists';

  @override
  String get searchStocks => 'Search stocks by symbol or name...';

  @override
  String get noStocksFound => 'No stocks found';

  @override
  String get buy => 'BUY';

  @override
  String get sell => 'SELL';

  @override
  String get quantity => 'Quantity';

  @override
  String get quantityShares => 'Quantity (Shares)';

  @override
  String get totalValue => 'Total Value';

  @override
  String get estimatedOrderValue => 'Estimated Order Value';

  @override
  String get availableBalance => 'Available Balance';

  @override
  String get insufficientBalance => 'Insufficient wallet balance';

  @override
  String get insufficientHolding => 'Cannot sell more than held quantity';

  @override
  String get invalidQuantity => 'Quantity must be greater than 0';

  @override
  String get submitOrder => 'SUBMIT ORDER';

  @override
  String get confirmBuyOrder => 'CONFIRM BUY ORDER';

  @override
  String get confirmSellOrder => 'CONFIRM SELL ORDER';

  @override
  String get orderConfirmed => 'Order Confirmed';

  @override
  String get orderReceipt => 'Order Execution Receipt';

  @override
  String get orderExecutedSuccessfully => 'Order Executed Successfully!';

  @override
  String get executedLtp => 'Executed LTP';

  @override
  String get updatedWalletBalance => 'Updated Wallet Balance';

  @override
  String get timestamp => 'Timestamp';

  @override
  String get orderFailed => 'Order failed';

  @override
  String get holdingsAndPortfolio => 'Holdings & Portfolio';

  @override
  String get refreshPortfolio => 'Refresh Portfolio';

  @override
  String get totalInvested => 'Total Invested';

  @override
  String get currentValue => 'Current Value';

  @override
  String get totalPnL => 'Total P&L';

  @override
  String get avgCost => 'Avg Cost';

  @override
  String get noHoldingsYet => 'No Holdings Yet';

  @override
  String get emptyHoldingsDescription =>
      'Your portfolio is currently empty. Buy stocks from Market or Watchlist to see them listed here.';

  @override
  String get orderHistory => 'Order History';

  @override
  String get noOrdersYet => 'No Orders Placed Yet';

  @override
  String get emptyOrdersDescription =>
      'Your executed market buy and sell orders will appear here chronologically.';

  @override
  String get debugFeedSettings => 'Debug & Feed Settings';

  @override
  String get tickRateController => 'Tick Rate Controller';

  @override
  String get performanceOverlay => 'Performance Overlay';

  @override
  String get displayPerfGraphs => 'Display Flutter GPU/CPU performance graphs';

  @override
  String get resetFeed => 'Reset Feed (Restore Seed Prices)';

  @override
  String get feedResetSuccess => 'Feed reset to seed prices.';

  @override
  String get stressMode => 'STRESS MODE';

  @override
  String get selectLanguage => 'Select Region / Locale';

  @override
  String get englishIndia => 'English (India - ₹)';

  @override
  String get englishUS => 'English (United States - \$)';

  @override
  String get sortPnlDesc => 'P&L High → Low';

  @override
  String get sortPnlAsc => 'P&L Low → High';

  @override
  String get sortSymbolAsc => 'Symbol A → Z';

  @override
  String get sortValueDesc => 'Current Value High → Low';

  @override
  String get watchlistNameHint => 'Watchlist name, e.g. Banks';

  @override
  String noStocksMatching(String query) {
    return 'No stocks matching \"$query\"';
  }

  @override
  String get priceUnavailable => 'Live price unavailable for this stock';

  @override
  String get cashAvailable => 'Cash available';
}

/// The translations for English, as used in India (`en_IN`).
class AppLocalizationsEnIn extends AppLocalizationsEn {
  AppLocalizationsEnIn() : super('en_IN');

  @override
  String get appTitle => 'ApexTrader';

  @override
  String get market => 'Market';

  @override
  String get watchlist => 'Watchlist';

  @override
  String get watchlists => 'Watchlists';

  @override
  String get portfolio => 'Portfolio';

  @override
  String get orders => 'Orders';

  @override
  String get live => 'Live';

  @override
  String get add => 'Add';

  @override
  String get addStocks => 'Add Stocks';

  @override
  String get create => 'Create';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get remove => 'Remove';

  @override
  String get newList => 'New List';

  @override
  String get done => 'Done';

  @override
  String get createWatchlist => 'Create Watchlist';

  @override
  String get renameWatchlist => 'Rename Watchlist';

  @override
  String get deleteWatchlist => 'Delete Watchlist';

  @override
  String get emptyWatchlist => 'Watchlist is empty. Tap \"+\" to add stocks.';

  @override
  String get noActiveWatchlist => 'No active watchlist found';

  @override
  String get watchlistNameEmpty => 'Watchlist name cannot be empty';

  @override
  String get watchlistNameExists => 'Watchlist with this name already exists';

  @override
  String get searchStocks => 'Search stocks by symbol or name...';

  @override
  String get noStocksFound => 'No stocks found';

  @override
  String get buy => 'BUY';

  @override
  String get sell => 'SELL';

  @override
  String get quantity => 'Quantity';

  @override
  String get quantityShares => 'Quantity (Shares)';

  @override
  String get totalValue => 'Total Value';

  @override
  String get estimatedOrderValue => 'Estimated Order Value';

  @override
  String get availableBalance => 'Available Balance';

  @override
  String get insufficientBalance => 'Insufficient wallet balance';

  @override
  String get insufficientHolding => 'Cannot sell more than held quantity';

  @override
  String get invalidQuantity => 'Quantity must be greater than 0';

  @override
  String get submitOrder => 'SUBMIT ORDER';

  @override
  String get confirmBuyOrder => 'CONFIRM BUY ORDER';

  @override
  String get confirmSellOrder => 'CONFIRM SELL ORDER';

  @override
  String get orderConfirmed => 'Order Confirmed';

  @override
  String get orderReceipt => 'Order Execution Receipt';

  @override
  String get orderExecutedSuccessfully => 'Order Executed Successfully!';

  @override
  String get executedLtp => 'Executed LTP';

  @override
  String get updatedWalletBalance => 'Updated Wallet Balance';

  @override
  String get timestamp => 'Timestamp';

  @override
  String get orderFailed => 'Order failed';

  @override
  String get holdingsAndPortfolio => 'Holdings & Portfolio';

  @override
  String get refreshPortfolio => 'Refresh Portfolio';

  @override
  String get totalInvested => 'Total Invested';

  @override
  String get currentValue => 'Current Value';

  @override
  String get totalPnL => 'Total P&L';

  @override
  String get avgCost => 'Avg Cost';

  @override
  String get noHoldingsYet => 'No Holdings Yet';

  @override
  String get emptyHoldingsDescription =>
      'Your portfolio is currently empty. Buy stocks from Market or Watchlist to see them listed here.';

  @override
  String get orderHistory => 'Order History';

  @override
  String get noOrdersYet => 'No Orders Placed Yet';

  @override
  String get emptyOrdersDescription =>
      'Your executed market buy and sell orders will appear here chronologically.';

  @override
  String get debugFeedSettings => 'Debug & Feed Settings';

  @override
  String get tickRateController => 'Tick Rate Controller';

  @override
  String get performanceOverlay => 'Performance Overlay';

  @override
  String get displayPerfGraphs => 'Display Flutter GPU/CPU performance graphs';

  @override
  String get resetFeed => 'Reset Feed (Restore Seed Prices)';

  @override
  String get feedResetSuccess => 'Feed reset to seed prices.';

  @override
  String get stressMode => 'STRESS MODE';

  @override
  String get selectLanguage => 'Select Region / Locale';

  @override
  String get englishIndia => 'English (India - ₹)';

  @override
  String get englishUS => 'English (United States - \$)';

  @override
  String get sortPnlDesc => 'P&L High → Low';

  @override
  String get sortPnlAsc => 'P&L Low → High';

  @override
  String get sortSymbolAsc => 'Symbol A → Z';

  @override
  String get sortValueDesc => 'Current Value High → Low';

  @override
  String get watchlistNameHint => 'Watchlist name, e.g. Banks';

  @override
  String noStocksMatching(String query) {
    return 'No stocks matching \"$query\"';
  }

  @override
  String get priceUnavailable => 'Live price unavailable for this stock';

  @override
  String get cashAvailable => 'Cash available';
}

/// The translations for English, as used in the United States (`en_US`).
class AppLocalizationsEnUs extends AppLocalizationsEn {
  AppLocalizationsEnUs() : super('en_US');

  @override
  String get appTitle => 'ApexTrader';

  @override
  String get market => 'Markets';

  @override
  String get watchlist => 'Watchlist';

  @override
  String get watchlists => 'Watchlists';

  @override
  String get portfolio => 'Portfolio';

  @override
  String get orders => 'Orders';

  @override
  String get live => 'LIVE';

  @override
  String get add => 'Add';

  @override
  String get addStocks => 'Add Equities';

  @override
  String get create => 'Create';

  @override
  String get cancel => 'Cancel';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get remove => 'Remove';

  @override
  String get newList => 'New List';

  @override
  String get done => 'Done';

  @override
  String get createWatchlist => 'Create Watchlist';

  @override
  String get renameWatchlist => 'Rename Watchlist';

  @override
  String get deleteWatchlist => 'Delete Watchlist';

  @override
  String get emptyWatchlist => 'Watchlist is empty. Tap \"+\" to add equities.';

  @override
  String get noActiveWatchlist => 'No active watchlist found';

  @override
  String get watchlistNameEmpty => 'Watchlist name cannot be empty';

  @override
  String get watchlistNameExists => 'Watchlist with this name already exists';

  @override
  String get searchStocks => 'Search equities by symbol or name...';

  @override
  String get noStocksFound => 'No equities found';

  @override
  String get buy => 'BUY';

  @override
  String get sell => 'SELL';

  @override
  String get quantity => 'Shares / Qty';

  @override
  String get quantityShares => 'Quantity (Shares)';

  @override
  String get totalValue => 'Total Order Value';

  @override
  String get estimatedOrderValue => 'Estimated Order Value';

  @override
  String get availableBalance => 'Buying Power';

  @override
  String get insufficientBalance => 'Insufficient buying power';

  @override
  String get insufficientHolding => 'Exceeds position share quantity';

  @override
  String get invalidQuantity => 'Quantity must be a positive integer';

  @override
  String get submitOrder => 'PLACE MARKET ORDER';

  @override
  String get confirmBuyOrder => 'CONFIRM BUY ORDER';

  @override
  String get confirmSellOrder => 'CONFIRM SELL ORDER';

  @override
  String get orderConfirmed => 'Order Executed';

  @override
  String get orderReceipt => 'Trade Execution Receipt';

  @override
  String get orderExecutedSuccessfully => 'Order Executed Successfully!';

  @override
  String get executedLtp => 'Executed Price';

  @override
  String get updatedWalletBalance => 'Remaining Buying Power';

  @override
  String get timestamp => 'Timestamp';

  @override
  String get orderFailed => 'Order failed';

  @override
  String get holdingsAndPortfolio => 'Portfolio Positions';

  @override
  String get refreshPortfolio => 'Refresh Positions';

  @override
  String get totalInvested => 'Cost Basis';

  @override
  String get currentValue => 'Market Value';

  @override
  String get totalPnL => 'Unrealized P&L';

  @override
  String get avgCost => 'Avg Price';

  @override
  String get noHoldingsYet => 'No Positions Yet';

  @override
  String get emptyHoldingsDescription =>
      'Your portfolio is currently empty. Buy equities from Markets or Watchlist to see them listed here.';

  @override
  String get orderHistory => 'Trade History';

  @override
  String get noOrdersYet => 'No Trades Executed Yet';

  @override
  String get emptyOrdersDescription =>
      'Your executed market buy and sell orders will appear here chronologically.';

  @override
  String get debugFeedSettings => 'Settings & Feed Control';

  @override
  String get tickRateController => 'Market Stream Speed';

  @override
  String get performanceOverlay => 'Performance Overlay';

  @override
  String get displayPerfGraphs => 'Display Flutter GPU/CPU performance graphs';

  @override
  String get resetFeed => 'Reset Market Prices';

  @override
  String get feedResetSuccess => 'Market prices reset.';

  @override
  String get stressMode => 'STRESS MODE';

  @override
  String get selectLanguage => 'Select Region / Locale';

  @override
  String get englishIndia => 'English (India - ₹)';

  @override
  String get englishUS => 'English (United States - \$)';

  @override
  String get sortPnlDesc => 'P&L High → Low';

  @override
  String get sortPnlAsc => 'P&L Low → High';

  @override
  String get sortSymbolAsc => 'Symbol A → Z';

  @override
  String get sortValueDesc => 'Market Value High → Low';

  @override
  String get watchlistNameHint => 'Watchlist name, e.g. Banks';

  @override
  String noStocksMatching(String query) {
    return 'No stocks matching \"$query\"';
  }

  @override
  String get priceUnavailable => 'Live price unavailable for this stock';

  @override
  String get cashAvailable => 'Cash available';
}
