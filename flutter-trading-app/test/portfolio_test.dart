import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/core/storage.dart';
import 'package:trading_app/features/holdings/holdings_screen.dart';
import 'package:trading_app/features/trading/models.dart';
import 'package:trading_app/features/trading/portfolio.dart';
import 'package:trading_app/market/market_feed.dart';

void main() {
  late InMemoryStore store;
  late MarketFeed feed;
  late Portfolio p;

  setUp(() {
    store = InMemoryStore();
    feed = MarketFeed();
    p = Portfolio(store, feed);
  });

  test('buy fills at the LTP at submit time and debits exactly', () {
    feed.setPrice('TCS', const Money(300005));
    final o = p.placeMarketOrder(symbol: 'TCS', side: OrderSide.buy, quantity: 3);
    expect(o.price, const Money(300005));
    expect(p.balance, Portfolio.startingBalance - const Money(900015));
    expect(p.holdingOf('TCS')!.averagePrice, const Money(300005));
  });

  test('average cost, partial sell, realised P&L, full exit', () {
    feed.setPrice('ITC', const Money(40000));
    p.placeMarketOrder(symbol: 'ITC', side: OrderSide.buy, quantity: 2);
    feed.setPrice('ITC', const Money(41005));
    p.placeMarketOrder(symbol: 'ITC', side: OrderSide.buy, quantity: 1);
    final h = p.holdingOf('ITC')!;
    expect(h.invested, const Money(121005));
    expect(h.averagePrice, const Money(40335));

    feed.setPrice('ITC', const Money(42000));
    final sell = p.placeMarketOrder(symbol: 'ITC', side: OrderSide.sell, quantity: 1);
    expect(sell.realizedPnl, const Money(42000 - 40335));
    expect(p.heldQuantity('ITC'), 2);
    p.placeMarketOrder(symbol: 'ITC', side: OrderSide.sell, quantity: 2);
    expect(p.holdingOf('ITC'), isNull);
    expect(p.balance, Portfolio.startingBalance - const Money(121005) + const Money(42000 * 3));
  });

  test('rejects overspend and overselling without side effects', () {
    expect(
        () => p.placeMarketOrder(symbol: 'LT', side: OrderSide.buy, quantity: 100000), throwsA(isA<OrderRejected>()));
    expect(() => p.placeMarketOrder(symbol: 'LT', side: OrderSide.sell, quantity: 1), throwsA(isA<OrderRejected>()));
    expect(p.balance, Portfolio.startingBalance);
    expect(p.orders, isEmpty);
  });

  test('persists and restores balance, holdings and orders', () {
    p.placeMarketOrder(symbol: 'SBIN', side: OrderSide.buy, quantity: 7);
    final restored = Portfolio(store, feed);
    expect(restored.balance, p.balance);
    expect(restored.heldQuantity('SBIN'), 7);
    expect(restored.orders.single.symbol, 'SBIN');
  });

  test('summary totals equal the sum of rows; sorting', () {
    p.placeMarketOrder(symbol: 'SBIN', side: OrderSide.buy, quantity: 7);
    p.placeMarketOrder(symbol: 'INFY', side: OrderSide.buy, quantity: 3);
    p.placeMarketOrder(symbol: 'AXISBANK', side: OrderSide.buy, quantity: 5);
    for (var i = 0; i < 500; i++) {
      feed.tick(feed.symbols[i % feed.symbols.length]);
    }
    Money ltp(String s) => feed.quote(s).ltp;
    final t = HoldingsTotals(p.holdings, ltp);
    final rows = p.holdings.fold(Money.zero, (a, h) => a + h.pnl(ltp(h.symbol)));
    expect(t.pnl, rows);
    expect(sortHoldings(p.holdings, HoldingSort.symbol, ltp).map((h) => h.symbol), ['AXISBANK', 'INFY', 'SBIN']);
    final byPnl = sortHoldings(p.holdings, HoldingSort.pnl, ltp);
    for (var i = 1; i < byPnl.length; i++) {
      expect(byPnl[i - 1].pnl(ltp(byPnl[i - 1].symbol)) >= byPnl[i].pnl(ltp(byPnl[i].symbol)), isTrue);
    }
  });
}
