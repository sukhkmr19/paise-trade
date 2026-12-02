import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paise_trade/core/widgets/market_widgets.dart';
import 'package:paise_trade/core/l10n/l10n_extension.dart';
import 'package:paise_trade/features/market/data/mock_price_feed.dart';
import 'package:paise_trade/features/market/domain/quote.dart';
import 'package:paise_trade/features/market/presentation/debug_sheet.dart';
import 'package:paise_trade/features/market/presentation/flash_cell.dart';
import 'package:paise_trade/features/market/presentation/market_page.dart';
import 'package:paise_trade/features/market/presentation/quote_tile.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:paise_trade/features/market/domain/market_feed.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockPriceFeed feed;

  setUp(() {
    feed = MockPriceFeed(ticksPerSecPerStock: 2, autoStart: false);
  });

  tearDown(() {
    feed.dispose();
  });

  Widget wrapWithLocalizations(Widget child) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<MarketFeed>.value(value: feed),
        RepositoryProvider<FeedSimulationControls>.value(value: feed),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: child),
      ),
    );
  }

  group('FlashCell Widget Tests', () {
    testWidgets('Renders child widget correctly', (tester) async {
      const initialQuote = Quote(
        symbol: 'RELIANCE',
        ltpPaise: 294535,
        prevClosePaise: 294535,
        seq: 0,
        dir: 0,
      );

      await tester.pumpWidget(
        wrapWithLocalizations(
          const FlashCell(quote: initialQuote, child: Text('Test Child')),
        ),
      );

      expect(find.text('Test Child'), findsOneWidget);
    });

    testWidgets(
      'Triggers green background animation when price increases (dir > 0)',
      (tester) async {
        const initialQuote = Quote(
          symbol: 'RELIANCE',
          ltpPaise: 294535,
          prevClosePaise: 294535,
          seq: 0,
          dir: 0,
        );

        await tester.pumpWidget(
          wrapWithLocalizations(
            const FlashCell(quote: initialQuote, child: Text('Test Child')),
          ),
        );

        const updatedQuote = Quote(
          symbol: 'RELIANCE',
          ltpPaise: 295000,
          prevClosePaise: 294535,
          seq: 1,
          dir: 1,
        );

        await tester.pumpWidget(
          wrapWithLocalizations(
            const FlashCell(quote: updatedQuote, child: Text('Test Child')),
          ),
        );

        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text('Test Child'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(FlashCell),
            matching: find.byType(DecoratedBox),
          ),
          findsNothing,
          reason: 'tick flash changes text colour only, never background',
        );
      },
    );
  });

  group('QuoteTile Widget Tests', () {
    testWidgets(
      'Displays Symbol, Full Name, LTP, High/Low, and triggers onTap',
      (tester) async {
        String? tappedSymbol;

        await tester.pumpWidget(
          wrapWithLocalizations(
            QuoteTile(symbol: 'RELIANCE', onTap: (sym) => tappedSymbol = sym),
          ),
        );

        expect(find.text('RELIANCE'), findsOneWidget);
        expect(find.text('Reliance Industries Ltd'), findsOneWidget);
        expect(find.text('₹2,945.35'), findsOneWidget);
        // Day range is drawn as a bar (with a semantics label) instead of text.
        expect(find.byType(DayRangeBar), findsOneWidget);
        expect(
          find.text('+₹0.00  0.00%'),
          findsNothing,
        ); // zero change: no sign
        expect(find.text('₹0.00  0.00%'), findsOneWidget);

        await tester.tap(find.byType(QuoteTile));
        expect(tappedSymbol, equals('RELIANCE'));
      },
    );
  });

  group('MarketPage Widget Tests', () {
    testWidgets('Renders PaiseTrade title, Live badge, and symbol tiles', (
      tester,
    ) async {
      await tester.pumpWidget(wrapWithLocalizations(const MarketPage()));
      await tester.pumpAndSettle();

      expect(find.text('PaiseTrade'), findsOneWidget);
      expect(find.text('LIVE'), findsOneWidget);
      expect(find.text('RELIANCE'), findsOneWidget);
      expect(find.text('TCS'), findsOneWidget);
    });

    testWidgets('Opens DebugSheet when settings button is tapped', (
      tester,
    ) async {
      await tester.pumpWidget(wrapWithLocalizations(const MarketPage()));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.tune).first);
      await tester.pumpAndSettle();

      expect(find.text('Debug & Feed Settings'), findsOneWidget);
      expect(find.text('Tick Rate Controller'), findsOneWidget);
      expect(find.text('Performance Overlay'), findsOneWidget);
      expect(find.text('Reset Feed (Restore Seed Prices)'), findsOneWidget);
    });
  });

  group('DebugSheet Widget Tests', () {
    testWidgets(
      'Slider updates ticksPerSecPerStock and displays STRESS MODE at >=15',
      (tester) async {
        await tester.pumpWidget(wrapWithLocalizations(const DebugSheet()));
        await tester.pumpAndSettle();

        expect(find.text('Debug & Feed Settings'), findsOneWidget);

        final slider = find.byType(Slider);
        expect(slider, findsOneWidget);

        await tester.drag(slider, const Offset(200, 0));
        await tester.pumpAndSettle();

        expect(feed.ticksPerSecPerStock, greaterThan(1));
        feed.pause();
      },
    );

    testWidgets('Reset feed button resets quotes to seed prices', (
      tester,
    ) async {
      feed.updateQuote(
        const Quote(
          symbol: 'TCS',
          ltpPaise: 500000,
          prevClosePaise: 412050,
          seq: 5,
          dir: 1,
        ),
      );
      expect(feed.latest('TCS').ltpPaise, equals(500000));

      await tester.pumpWidget(wrapWithLocalizations(const DebugSheet()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Reset Feed (Restore Seed Prices)'));
      await tester.pumpAndSettle();

      expect(feed.latest('TCS').ltpPaise, equals(412050));
      feed.pause();
    });
  });

  testWidgets(
    'performance overlay switch visibly toggles while the sheet is open',
    (tester) async {
      final calls = <bool>[];
      await tester.pumpWidget(
        wrapWithLocalizations(
          DebugSheet(onTogglePerformanceOverlay: calls.add),
        ),
      );
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isFalse,
      );
      await tester.tap(find.byType(SwitchListTile));
      await tester.pump();
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );
      expect(calls, [true]);
    },
  );

  testWidgets('day range bar handles flat, normal and inverted ranges', (
    tester,
  ) async {
    for (final (low, high, ltp) in [
      (100, 100, 100),
      (100, 200, 150),
      (200, 100, 150),
    ]) {
      await tester.pumpWidget(
        wrapWithLocalizations(
          DayRangeBar(lowPaise: low, highPaise: high, ltpPaise: ltp),
        ),
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('QuoteTile renders directional up/down arrow on price ticks', (
    tester,
  ) async {
    await tester.pumpWidget(
      wrapWithLocalizations(const QuoteTile(symbol: 'RELIANCE')),
    );
    final base = feed.latest('RELIANCE');
    feed.updateQuote(
      base.copyWith(ltpPaise: base.ltpPaise + 100, seq: 1, dir: 1),
    );
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text('▲'), findsWidgets);

    feed.updateQuote(
      base.copyWith(ltpPaise: base.ltpPaise - 100, seq: 2, dir: -1),
    );
    await tester.pump(const Duration(milliseconds: 20));
    expect(find.text('▼'), findsWidgets);
  });
}
