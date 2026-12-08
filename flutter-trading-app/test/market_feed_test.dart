import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/stocks.dart';
import 'package:trading_app/market/market_feed.dart';

void main() {
  test('ticks stay on the 0.05 grid and within the circuit band', () {
    final feed = MarketFeed(random: Random(1));
    for (var i = 0; i < 20000; i++) {
      feed.tick('RELIANCE');
    }
    final q = feed.quote('RELIANCE');
    final ref = kStocksBySymbol['RELIANCE']!.openPrice.paise;
    expect(q.ltp.paise % 5, 0);
    expect(q.ltp.paise, inInclusiveRange(ref * 90 ~/ 100, ref * 110 ~/ 100));
  });

  test('a tick on one symbol only notifies that symbol', () {
    final feed = MarketFeed();
    var tcs = 0, infy = 0;
    feed.watch('TCS').addListener(() => tcs++);
    feed.watch('INFY').addListener(() => infy++);
    feed.tick('TCS');
    expect((tcs, infy), (1, 0));
  });
}
