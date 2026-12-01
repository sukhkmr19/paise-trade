import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// The title of the application
  ///
  /// In en, this message translates to:
  /// **'ApexTrader'**
  String get appTitle;

  /// No description provided for @market.
  ///
  /// In en, this message translates to:
  /// **'Market'**
  String get market;

  /// No description provided for @watchlist.
  ///
  /// In en, this message translates to:
  /// **'Watchlist'**
  String get watchlist;

  /// No description provided for @watchlists.
  ///
  /// In en, this message translates to:
  /// **'Watchlists'**
  String get watchlists;

  /// No description provided for @portfolio.
  ///
  /// In en, this message translates to:
  /// **'Portfolio'**
  String get portfolio;

  /// No description provided for @orders.
  ///
  /// In en, this message translates to:
  /// **'Orders'**
  String get orders;

  /// No description provided for @live.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get live;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @addStocks.
  ///
  /// In en, this message translates to:
  /// **'Add Stocks'**
  String get addStocks;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @newList.
  ///
  /// In en, this message translates to:
  /// **'New List'**
  String get newList;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @createWatchlist.
  ///
  /// In en, this message translates to:
  /// **'Create Watchlist'**
  String get createWatchlist;

  /// No description provided for @renameWatchlist.
  ///
  /// In en, this message translates to:
  /// **'Rename Watchlist'**
  String get renameWatchlist;

  /// No description provided for @deleteWatchlist.
  ///
  /// In en, this message translates to:
  /// **'Delete Watchlist'**
  String get deleteWatchlist;

  /// No description provided for @emptyWatchlist.
  ///
  /// In en, this message translates to:
  /// **'Watchlist is empty. Tap \"+\" to add stocks.'**
  String get emptyWatchlist;

  /// No description provided for @noActiveWatchlist.
  ///
  /// In en, this message translates to:
  /// **'No active watchlist found'**
  String get noActiveWatchlist;

  /// No description provided for @watchlistNameEmpty.
  ///
  /// In en, this message translates to:
  /// **'Watchlist name cannot be empty'**
  String get watchlistNameEmpty;

  /// No description provided for @watchlistNameExists.
  ///
  /// In en, this message translates to:
  /// **'Watchlist with this name already exists'**
  String get watchlistNameExists;

  /// No description provided for @searchStocks.
  ///
  /// In en, this message translates to:
  /// **'Search stocks by symbol or name...'**
  String get searchStocks;

  /// No description provided for @noStocksFound.
  ///
  /// In en, this message translates to:
  /// **'No stocks found'**
  String get noStocksFound;

  /// No description provided for @buy.
  ///
  /// In en, this message translates to:
  /// **'BUY'**
  String get buy;

  /// No description provided for @sell.
  ///
  /// In en, this message translates to:
  /// **'SELL'**
  String get sell;

  /// No description provided for @quantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get quantity;

  /// No description provided for @totalValue.
  ///
  /// In en, this message translates to:
  /// **'Total Value'**
  String get totalValue;

  /// No description provided for @estimatedOrderValue.
  ///
  /// In en, this message translates to:
  /// **'Estimated Order Value'**
  String get estimatedOrderValue;

  /// No description provided for @availableBalance.
  ///
  /// In en, this message translates to:
  /// **'Available Balance'**
  String get availableBalance;

  /// No description provided for @insufficientBalance.
  ///
  /// In en, this message translates to:
  /// **'Insufficient wallet balance'**
  String get insufficientBalance;

  /// No description provided for @insufficientHolding.
  ///
  /// In en, this message translates to:
  /// **'Cannot sell more than held quantity'**
  String get insufficientHolding;

  /// No description provided for @invalidQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity must be greater than 0'**
  String get invalidQuantity;

  /// No description provided for @confirmBuyOrder.
  ///
  /// In en, this message translates to:
  /// **'CONFIRM BUY ORDER'**
  String get confirmBuyOrder;

  /// No description provided for @confirmSellOrder.
  ///
  /// In en, this message translates to:
  /// **'CONFIRM SELL ORDER'**
  String get confirmSellOrder;

  /// No description provided for @orderReceipt.
  ///
  /// In en, this message translates to:
  /// **'Order Execution Receipt'**
  String get orderReceipt;

  /// No description provided for @orderExecutedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Order Executed Successfully!'**
  String get orderExecutedSuccessfully;

  /// No description provided for @executedLtp.
  ///
  /// In en, this message translates to:
  /// **'Executed LTP'**
  String get executedLtp;

  /// No description provided for @updatedWalletBalance.
  ///
  /// In en, this message translates to:
  /// **'Updated Wallet Balance'**
  String get updatedWalletBalance;

  /// No description provided for @timestamp.
  ///
  /// In en, this message translates to:
  /// **'Timestamp'**
  String get timestamp;

  /// No description provided for @orderFailed.
  ///
  /// In en, this message translates to:
  /// **'Order failed'**
  String get orderFailed;

  /// No description provided for @holdingsAndPortfolio.
  ///
  /// In en, this message translates to:
  /// **'Holdings & Portfolio'**
  String get holdingsAndPortfolio;

  /// No description provided for @refreshPortfolio.
  ///
  /// In en, this message translates to:
  /// **'Refresh Portfolio'**
  String get refreshPortfolio;

  /// No description provided for @totalInvested.
  ///
  /// In en, this message translates to:
  /// **'Total Invested'**
  String get totalInvested;

  /// No description provided for @currentValue.
  ///
  /// In en, this message translates to:
  /// **'Current Value'**
  String get currentValue;

  /// No description provided for @totalPnL.
  ///
  /// In en, this message translates to:
  /// **'Total P&L'**
  String get totalPnL;

  /// No description provided for @realizedPnl.
  ///
  /// In en, this message translates to:
  /// **'Realized P&L'**
  String get realizedPnl;

  /// No description provided for @noHoldingsYet.
  ///
  /// In en, this message translates to:
  /// **'No Holdings Yet'**
  String get noHoldingsYet;

  /// No description provided for @emptyHoldingsDescription.
  ///
  /// In en, this message translates to:
  /// **'Your portfolio is currently empty. Buy stocks from Market or Watchlist to see them listed here.'**
  String get emptyHoldingsDescription;

  /// No description provided for @orderHistory.
  ///
  /// In en, this message translates to:
  /// **'Order History'**
  String get orderHistory;

  /// No description provided for @noOrdersYet.
  ///
  /// In en, this message translates to:
  /// **'No Orders Placed Yet'**
  String get noOrdersYet;

  /// No description provided for @emptyOrdersDescription.
  ///
  /// In en, this message translates to:
  /// **'Your executed market buy and sell orders will appear here chronologically.'**
  String get emptyOrdersDescription;

  /// No description provided for @debugFeedSettings.
  ///
  /// In en, this message translates to:
  /// **'Debug & Feed Settings'**
  String get debugFeedSettings;

  /// No description provided for @tickRateController.
  ///
  /// In en, this message translates to:
  /// **'Tick Rate Controller'**
  String get tickRateController;

  /// No description provided for @performanceOverlay.
  ///
  /// In en, this message translates to:
  /// **'Performance Overlay'**
  String get performanceOverlay;

  /// No description provided for @displayPerfGraphs.
  ///
  /// In en, this message translates to:
  /// **'Display Flutter GPU/CPU performance graphs'**
  String get displayPerfGraphs;

  /// No description provided for @resetFeed.
  ///
  /// In en, this message translates to:
  /// **'Reset Feed (Restore Seed Prices)'**
  String get resetFeed;

  /// No description provided for @feedResetSuccess.
  ///
  /// In en, this message translates to:
  /// **'Feed reset to seed prices.'**
  String get feedResetSuccess;

  /// No description provided for @stressMode.
  ///
  /// In en, this message translates to:
  /// **'STRESS MODE'**
  String get stressMode;

  /// No description provided for @watchlistNameHint.
  ///
  /// In en, this message translates to:
  /// **'Watchlist name, e.g. Banks'**
  String get watchlistNameHint;

  /// No description provided for @noStocksMatching.
  ///
  /// In en, this message translates to:
  /// **'No stocks matching \"{query}\"'**
  String noStocksMatching(String query);

  /// No description provided for @priceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Live price unavailable for this stock'**
  String get priceUnavailable;

  /// No description provided for @cashAvailable.
  ///
  /// In en, this message translates to:
  /// **'Cash available'**
  String get cashAvailable;

  /// No description provided for @genericError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get genericError;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save your changes. Please try again.'**
  String get saveFailed;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @loadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load your data'**
  String get loadFailedTitle;

  /// No description provided for @sharesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 share} other{{count} shares}}'**
  String sharesCount(int count);

  /// No description provided for @ordersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 order} other{{count} orders}}'**
  String ordersCount(int count);

  /// No description provided for @orderPlacedSnack.
  ///
  /// In en, this message translates to:
  /// **'Order placed: {symbol}'**
  String orderPlacedSnack(String symbol);

  /// No description provided for @createFirstWatchlist.
  ///
  /// In en, this message translates to:
  /// **'Create a watchlist to track stocks you care about.'**
  String get createFirstWatchlist;

  /// No description provided for @emptyWatchlistDescription.
  ///
  /// In en, this message translates to:
  /// **'Add stocks to follow their live prices here.'**
  String get emptyWatchlistDescription;

  /// No description provided for @advancingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} advancing'**
  String advancingCount(int count);

  /// No description provided for @decliningCount.
  ///
  /// In en, this message translates to:
  /// **'{count} declining'**
  String decliningCount(int count);

  /// No description provided for @unchangedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} unchanged'**
  String unchangedCount(int count);

  /// No description provided for @marketListHeader.
  ///
  /// In en, this message translates to:
  /// **'NSE · 10 stocks'**
  String get marketListHeader;

  /// No description provided for @marketListRight.
  ///
  /// In en, this message translates to:
  /// **'Day range · LTP'**
  String get marketListRight;

  /// No description provided for @sortTopPnl.
  ///
  /// In en, this message translates to:
  /// **'Top P&L'**
  String get sortTopPnl;

  /// No description provided for @sortWorstPnl.
  ///
  /// In en, this message translates to:
  /// **'Worst P&L'**
  String get sortWorstPnl;

  /// No description provided for @sortValue.
  ///
  /// In en, this message translates to:
  /// **'Value'**
  String get sortValue;

  /// No description provided for @sortName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get sortName;

  /// No description provided for @holdingsRight.
  ///
  /// In en, this message translates to:
  /// **'Value / P&L'**
  String get holdingsRight;

  /// No description provided for @ltpValue.
  ///
  /// In en, this message translates to:
  /// **'LTP {price}'**
  String ltpValue(String price);

  /// No description provided for @qtyAvg.
  ///
  /// In en, this message translates to:
  /// **'{shares} · avg {price}'**
  String qtyAvg(String shares, String price);

  /// No description provided for @positionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 position} other{{count} positions}}'**
  String positionsCount(int count);

  /// No description provided for @decreaseQty.
  ///
  /// In en, this message translates to:
  /// **'Decrease quantity'**
  String get decreaseQty;

  /// No description provided for @increaseQty.
  ///
  /// In en, this message translates to:
  /// **'Increase quantity'**
  String get increaseQty;

  /// No description provided for @maxQty.
  ///
  /// In en, this message translates to:
  /// **'Max · {qty}'**
  String maxQty(int qty);

  /// No description provided for @marketPrice.
  ///
  /// In en, this message translates to:
  /// **'Market price'**
  String get marketPrice;

  /// No description provided for @heldQuantity.
  ///
  /// In en, this message translates to:
  /// **'Held quantity'**
  String get heldQuantity;

  /// No description provided for @cashAfterOrder.
  ///
  /// In en, this message translates to:
  /// **'Cash after order'**
  String get cashAfterOrder;

  /// No description provided for @marketOrderNote.
  ///
  /// In en, this message translates to:
  /// **'Market order · executes at the price when you confirm'**
  String get marketOrderNote;

  /// No description provided for @orderId.
  ///
  /// In en, this message translates to:
  /// **'Order ID'**
  String get orderId;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @stockRemoved.
  ///
  /// In en, this message translates to:
  /// **'{symbol} removed'**
  String stockRemoved(String symbol);

  /// No description provided for @confirmDeleteWatchlist.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"? This cannot be undone.'**
  String confirmDeleteWatchlist(String name);

  /// No description provided for @reorder.
  ///
  /// In en, this message translates to:
  /// **'Reorder'**
  String get reorder;

  /// No description provided for @dayRangeLabel.
  ///
  /// In en, this message translates to:
  /// **'Day range {low} to {high}'**
  String dayRangeLabel(String low, String high);

  /// No description provided for @quoteSemantics.
  ///
  /// In en, this message translates to:
  /// **'{symbol}, {name}, {price}, {direction} {percent} percent'**
  String quoteSemantics(
    String symbol,
    String name,
    String price,
    String direction,
    String percent,
  );

  /// No description provided for @up.
  ///
  /// In en, this message translates to:
  /// **'up'**
  String get up;

  /// No description provided for @down.
  ///
  /// In en, this message translates to:
  /// **'down'**
  String get down;

  /// No description provided for @priceUnavailableShort.
  ///
  /// In en, this message translates to:
  /// **'{symbol}, price unavailable'**
  String priceUnavailableShort(String symbol);

  /// No description provided for @insufficientBalanceDetail.
  ///
  /// In en, this message translates to:
  /// **'{reason}: need {required}, available {available}'**
  String insufficientBalanceDetail(
    String reason,
    String required,
    String available,
  );

  /// No description provided for @insufficientHoldingDetail.
  ///
  /// In en, this message translates to:
  /// **'{reason} ({held} held)'**
  String insufficientHoldingDetail(String reason, int held);

  /// No description provided for @pickerAdded.
  ///
  /// In en, this message translates to:
  /// **'{symbol} added, tap to remove'**
  String pickerAdded(String symbol);

  /// No description provided for @pickerAdd.
  ///
  /// In en, this message translates to:
  /// **'Add {symbol}'**
  String pickerAdd(String symbol);

  /// No description provided for @ticksSliderLabel.
  ///
  /// In en, this message translates to:
  /// **'{n} ticks/sec/stock'**
  String ticksSliderLabel(int n);

  /// No description provided for @ticksSummary.
  ///
  /// In en, this message translates to:
  /// **'{perStock} ticks/sec/stock = {total} ticks/sec overall'**
  String ticksSummary(int perStock, int total);

  /// No description provided for @dayPnl.
  ///
  /// In en, this message translates to:
  /// **'Today\'s P&L'**
  String get dayPnl;

  /// No description provided for @performance.
  ///
  /// In en, this message translates to:
  /// **'Performance'**
  String get performance;

  /// No description provided for @todaysLow.
  ///
  /// In en, this message translates to:
  /// **'Today\'s low'**
  String get todaysLow;

  /// No description provided for @todaysHigh.
  ///
  /// In en, this message translates to:
  /// **'Today\'s high'**
  String get todaysHigh;

  /// No description provided for @previousClose.
  ///
  /// In en, this message translates to:
  /// **'Prev. close'**
  String get previousClose;

  /// No description provided for @watchlistOptions.
  ///
  /// In en, this message translates to:
  /// **'Watchlist options'**
  String get watchlistOptions;

  /// No description provided for @stocksCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 stock} other{{count} stocks}}'**
  String stocksCount(int count);

  /// No description provided for @profileAndWallet.
  ///
  /// In en, this message translates to:
  /// **'Profile & Wallet'**
  String get profileAndWallet;

  /// No description provided for @traderAccountName.
  ///
  /// In en, this message translates to:
  /// **'Apex Trader'**
  String get traderAccountName;

  /// No description provided for @traderAccountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Simulated NSE Trading Account'**
  String get traderAccountSubtitle;

  /// No description provided for @walletBalance.
  ///
  /// In en, this message translates to:
  /// **'Wallet Balance'**
  String get walletBalance;

  /// No description provided for @addMoney.
  ///
  /// In en, this message translates to:
  /// **'Add Money'**
  String get addMoney;

  /// No description provided for @addCustomAmount.
  ///
  /// In en, this message translates to:
  /// **'Custom amount (₹)'**
  String get addCustomAmount;

  /// No description provided for @topUpAmountHint.
  ///
  /// In en, this message translates to:
  /// **'Enter rupees, e.g. 25000'**
  String get topUpAmountHint;

  /// No description provided for @invalidTopUpAmount.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole amount between ₹1 and ₹1,00,00,000'**
  String get invalidTopUpAmount;

  /// No description provided for @walletCapReached.
  ///
  /// In en, this message translates to:
  /// **'Wallet limit is ₹10,00,00,000'**
  String get walletCapReached;

  /// No description provided for @walletToppedUp.
  ///
  /// In en, this message translates to:
  /// **'{amount} added to wallet'**
  String walletToppedUp(String amount);

  /// No description provided for @liveFeedStream.
  ///
  /// In en, this message translates to:
  /// **'Live Market Feed'**
  String get liveFeedStream;

  /// No description provided for @feedRunning.
  ///
  /// In en, this message translates to:
  /// **'Streaming live prices'**
  String get feedRunning;

  /// No description provided for @feedPaused.
  ///
  /// In en, this message translates to:
  /// **'Feed paused'**
  String get feedPaused;

  /// No description provided for @pauseFeed.
  ///
  /// In en, this message translates to:
  /// **'Pause Feed'**
  String get pauseFeed;

  /// No description provided for @resumeFeed.
  ///
  /// In en, this message translates to:
  /// **'Resume Feed'**
  String get resumeFeed;

  /// No description provided for @paused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get paused;

  /// No description provided for @accountSummary.
  ///
  /// In en, this message translates to:
  /// **'Account Summary'**
  String get accountSummary;

  /// No description provided for @activeWatchlists.
  ///
  /// In en, this message translates to:
  /// **'Active Watchlists'**
  String get activeWatchlists;

  /// No description provided for @resetPortfolio.
  ///
  /// In en, this message translates to:
  /// **'Reset Account & Wallet'**
  String get resetPortfolio;

  /// No description provided for @resetPortfolioSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Clears holdings & orders, restores ₹10,00,000 cash'**
  String get resetPortfolioSubtitle;

  /// No description provided for @resetPortfolioConfirm.
  ///
  /// In en, this message translates to:
  /// **'Reset your wallet back to ₹10,00,000 and clear all holdings and order history?'**
  String get resetPortfolioConfirm;

  /// No description provided for @portfolioResetSuccess.
  ///
  /// In en, this message translates to:
  /// **'Account reset to ₹10,00,000.00'**
  String get portfolioResetSuccess;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @selectedOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total} added'**
  String selectedOfTotal(int count, int total);

  /// No description provided for @addedLabel.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get addedLabel;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
