import 'package:flutter/foundation.dart';

import '../core/money.dart';

/// Immutable snapshot of a stock's price at one moment.
@immutable
class Quote {
  const Quote({
    required this.symbol,
    required this.ltp,
    required this.prevClose,
    required this.high,
    required this.low,
    required this.direction,
    required this.sequence,
  });

  factory Quote.initial(String symbol, Money price) => Quote(
        symbol: symbol,
        ltp: price,
        prevClose: price,
        high: price,
        low: price,
        direction: 0,
        sequence: 0,
      );

  final String symbol;

  /// Last traded price.
  final Money ltp;

  /// Reference price the day change is measured against.
  final Money prevClose;
  final Money high;
  final Money low;

  /// Direction of the last tick: 1 up, -1 down, 0 unchanged / initial.
  final int direction;

  /// Monotonic per-symbol tick counter. Lets widgets detect a fresh tick.
  final int sequence;

  Money get change => ltp - prevClose;
  double get changePercent => change.percentOf(prevClose);

  Quote next(Money price) => Quote(
        symbol: symbol,
        ltp: price,
        prevClose: prevClose,
        high: price > high ? price : high,
        low: price < low ? price : low,
        direction: (price - ltp).sign,
        sequence: sequence + 1,
      );
}
