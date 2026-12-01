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
  String get confirmBuyOrder => 'CONFIRM BUY ORDER';

  @override
  String get confirmSellOrder => 'CONFIRM SELL ORDER';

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
  String get realizedPnl => 'Realized P&L';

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
  String get watchlistNameHint => 'Watchlist name, e.g. Banks';

  @override
  String noStocksMatching(String query) {
    return 'No stocks matching \"$query\"';
  }

  @override
  String get priceUnavailable => 'Live price unavailable for this stock';

  @override
  String get cashAvailable => 'Cash available';

  @override
  String get genericError => 'Something went wrong. Please try again.';

  @override
  String get saveFailed => 'Could not save your changes. Please try again.';

  @override
  String get retry => 'Retry';

  @override
  String get loadFailedTitle => 'Couldn\'t load your data';

  @override
  String sharesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shares',
      one: '1 share',
    );
    return '$_temp0';
  }

  @override
  String ordersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count orders',
      one: '1 order',
    );
    return '$_temp0';
  }

  @override
  String orderPlacedSnack(String symbol) {
    return 'Order placed: $symbol';
  }

  @override
  String get createFirstWatchlist =>
      'Create a watchlist to track stocks you care about.';

  @override
  String get emptyWatchlistDescription =>
      'Add stocks to follow their live prices here.';

  @override
  String advancingCount(int count) {
    return '$count advancing';
  }

  @override
  String decliningCount(int count) {
    return '$count declining';
  }

  @override
  String unchangedCount(int count) {
    return '$count unchanged';
  }

  @override
  String get marketListHeader => 'NSE · 10 stocks';

  @override
  String get marketListRight => 'Day range · LTP';

  @override
  String get sortTopPnl => 'Top P&L';

  @override
  String get sortWorstPnl => 'Worst P&L';

  @override
  String get sortValue => 'Value';

  @override
  String get sortName => 'Name';

  @override
  String get holdingsRight => 'Value / P&L';

  @override
  String ltpValue(String price) {
    return 'LTP $price';
  }

  @override
  String qtyAvg(String shares, String price) {
    return '$shares · avg $price';
  }

  @override
  String positionsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count positions',
      one: '1 position',
    );
    return '$_temp0';
  }

  @override
  String get decreaseQty => 'Decrease quantity';

  @override
  String get increaseQty => 'Increase quantity';

  @override
  String maxQty(int qty) {
    return 'Max · $qty';
  }

  @override
  String get marketPrice => 'Market price';

  @override
  String get heldQuantity => 'Held quantity';

  @override
  String get cashAfterOrder => 'Cash after order';

  @override
  String get marketOrderNote =>
      'Market order · executes at the price when you confirm';

  @override
  String get orderId => 'Order ID';

  @override
  String get undo => 'Undo';

  @override
  String stockRemoved(String symbol) {
    return '$symbol removed';
  }

  @override
  String confirmDeleteWatchlist(String name) {
    return 'Delete \"$name\"? This cannot be undone.';
  }

  @override
  String get reorder => 'Reorder';

  @override
  String dayRangeLabel(String low, String high) {
    return 'Day range $low to $high';
  }

  @override
  String quoteSemantics(
    String symbol,
    String name,
    String price,
    String direction,
    String percent,
  ) {
    return '$symbol, $name, $price, $direction $percent percent';
  }

  @override
  String get up => 'up';

  @override
  String get down => 'down';

  @override
  String priceUnavailableShort(String symbol) {
    return '$symbol, price unavailable';
  }

  @override
  String insufficientBalanceDetail(
    String reason,
    String required,
    String available,
  ) {
    return '$reason: need $required, available $available';
  }

  @override
  String insufficientHoldingDetail(String reason, int held) {
    return '$reason ($held held)';
  }

  @override
  String pickerAdded(String symbol) {
    return '$symbol added, tap to remove';
  }

  @override
  String pickerAdd(String symbol) {
    return 'Add $symbol';
  }

  @override
  String ticksSliderLabel(int n) {
    return '$n ticks/sec/stock';
  }

  @override
  String ticksSummary(int perStock, int total) {
    return '$perStock ticks/sec/stock = $total ticks/sec overall';
  }

  @override
  String get dayPnl => 'Today\'s P&L';

  @override
  String get performance => 'Performance';

  @override
  String get todaysLow => 'Today\'s low';

  @override
  String get todaysHigh => 'Today\'s high';

  @override
  String get previousClose => 'Prev. close';

  @override
  String get watchlistOptions => 'Watchlist options';

  @override
  String stocksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count stocks',
      one: '1 stock',
    );
    return '$_temp0';
  }

  @override
  String get profileAndWallet => 'Profile & Wallet';

  @override
  String get traderAccountName => 'Apex Trader';

  @override
  String get traderAccountSubtitle => 'Simulated NSE Trading Account';

  @override
  String get walletBalance => 'Wallet Balance';

  @override
  String get addMoney => 'Add Money';

  @override
  String get addCustomAmount => 'Custom amount (₹)';

  @override
  String get topUpAmountHint => 'Enter rupees, e.g. 25000';

  @override
  String get invalidTopUpAmount =>
      'Enter a whole amount between ₹1 and ₹1,00,00,000';

  @override
  String get walletCapReached => 'Wallet limit is ₹10,00,00,000';

  @override
  String walletToppedUp(String amount) {
    return '$amount added to wallet';
  }

  @override
  String get liveFeedStream => 'Live Market Feed';

  @override
  String get feedRunning => 'Streaming live prices';

  @override
  String get feedPaused => 'Feed paused';

  @override
  String get pauseFeed => 'Pause Feed';

  @override
  String get resumeFeed => 'Resume Feed';

  @override
  String get paused => 'Paused';

  @override
  String get accountSummary => 'Account Summary';

  @override
  String get activeWatchlists => 'Active Watchlists';

  @override
  String get resetPortfolio => 'Reset Account & Wallet';

  @override
  String get resetPortfolioSubtitle =>
      'Clears holdings & orders, restores ₹10,00,000 cash';

  @override
  String get resetPortfolioConfirm =>
      'Reset your wallet back to ₹10,00,000 and clear all holdings and order history?';

  @override
  String get portfolioResetSuccess => 'Account reset to ₹10,00,000.00';

  @override
  String get reset => 'Reset';

  @override
  String selectedOfTotal(int count, int total) {
    return '$count of $total added';
  }

  @override
  String get addedLabel => 'Added';

  @override
  String get clearSearch => 'Clear search';
}
