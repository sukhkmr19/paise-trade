import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:trading_app/core/l10n/l10n_extension.dart';
import 'package:trading_app/features/market/data/mock_price_feed.dart';
import 'package:trading_app/features/market/domain/market_feed.dart';
import 'package:trading_app/features/market/domain/quote.dart';
import 'package:trading_app/features/portfolio/domain/holding.dart';
import 'package:trading_app/features/portfolio/presentation/aggregate_summary_card.dart';

void main() {
  testWidgets('#21/#22 summary total equals sum of rows after many ticks', (
    tester,
  ) async {
    final feed = PriceFeed.custom();
    const holdings = [
      Holding(symbol: 'TCS', quantity: 3, totalCostPaise: 1200000),
      Holding(symbol: 'ITC', quantity: 10, totalCostPaise: 470000),
      Holding(symbol: 'GONE', quantity: 2, totalCostPaise: 2000), // unknown
    ];
    await tester.pumpWidget(
      RepositoryProvider<MarketFeed>.value(
        value: feed,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(
            body: AggregateSummaryCard(holdings: holdings, cashPaise: 0),
          ),
        ),
      ),
    );
    for (var i = 0; i < 300; i++) {
      feed.generateNextTickForSymbol(i.isEven ? 'TCS' : 'ITC');
      if (i % 7 == 0) await tester.pump();
    }
    feed.flush();
    await tester.pump();

    int mark(Holding h) {
      final q = feed.latest(h.symbol);
      return q.isAvailable ? q.ltpPaise : h.avgCostPaise;
    }

    final expected = holdings.fold<int>(0, (a, h) => a + h.quantity * mark(h));
    final state = tester.state<AggregateSummaryCardState>(
      find.byType(AggregateSummaryCard),
    );
    expect(state.currentPaise, expected);
    expect(state.investedPaise, 1200000 + 470000 + 2000);
    // Today's P&L = sum of qty x (ltp - previous close) for priced symbols.
    int day(Holding h) {
      final q = feed.latest(h.symbol);
      return q.isAvailable ? h.quantity * (q.ltpPaise - q.prevClosePaise) : 0;
    }

    expect(state.dayPnlPaise, holdings.fold<int>(0, (a, h) => a + day(h)));

    // A manual quote change is also reflected.
    feed.updateQuote(
      const Quote(
        symbol: 'TCS',
        ltpPaise: 500000,
        prevClosePaise: 412050,
        seq: 999,
        dir: 1,
      ),
    );
    await tester.pump();
    expect(
      state.currentPaise,
      holdings.fold<int>(0, (a, h) => a + h.quantity * mark(h)),
    );
    feed.dispose();
  });
}
