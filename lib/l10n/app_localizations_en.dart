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
  String get sortPnlDesc => 'P&L: high to low';

  @override
  String get sortPnlAsc => 'P&L: low to high';

  @override
  String get sortSymbolAsc => 'Name';

  @override
  String get sortValueDesc => 'Value: high to low';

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
  String feedDiagnostics(int ticks, int watched) {
    return 'Ticks generated: $ticks · Symbols on screen: $watched';
  }
}
