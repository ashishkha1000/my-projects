import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/storage.dart';
import 'package:trading_app/features/settings/feed_settings.dart';
import 'package:trading_app/features/trading/portfolio.dart';
import 'package:trading_app/features/watchlist/watchlist_controller.dart';
import 'package:trading_app/features/watchlist/watchlist_repository.dart';
import 'package:trading_app/main.dart';
import 'package:trading_app/market/market_feed.dart';

void main() {
  testWidgets('watchlist -> ticket -> confirmation -> holdings, with live prices', (tester) async {
    final store = InMemoryStore();
    final feed = MarketFeed(); // not started: we drive ticks by hand
    final portfolio = Portfolio(store, feed);
    await tester.pumpWidget(TradingApp(
      feed: feed,
      watchlists: WatchlistController(WatchlistRepository(store)),
      portfolio: portfolio,
      feedSettings: FeedSettings(store, feed),
    ));
    await tester.pumpAndSettle();

    // Same stock in two lists shows the same live price.
    feed.setPrice('HDFCBANK', const Money(200000));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('2,000.00'), findsOneWidget);

    await tester.tap(find.text('HDFCBANK'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('qty-field')), '1.5');
    await tester.pump();
    expect(find.textContaining('whole number'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('qty-field')), '4');
    await tester.pump();

    // Price moves while the ticket is open; the fill uses the price at submit.
    feed.setPrice('HDFCBANK', const Money(201005));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('₹8,040.20'), findsOneWidget);
    await tester.tap(find.byKey(const Key('submit-order')));
    await tester.pumpAndSettle();
    expect(find.text('Order placed'), findsOneWidget);
    expect(portfolio.holdingOf('HDFCBANK')!.invested, const Money(804020));

    await tester.tap(find.byKey(const Key('confirmation-done')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Holdings'));
    await tester.pumpAndSettle();
    feed.setPrice('HDFCBANK', const Money(202005));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('+₹40.00'), findsOneWidget); // 4 x ₹10.00 gain
    expect(tester.widget<Text>(find.byKey(const Key('sum-pnl'))).data, startsWith('+₹40.00'));
  });
}
