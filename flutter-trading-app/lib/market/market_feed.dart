import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../core/money.dart';
import '../core/stocks.dart';
import 'quote.dart';

/// Live statistics about the feed, refreshed about once a second.
@immutable
class FeedStats {
  const FeedStats({
    required this.running,
    required this.ticksPerSecondPerStock,
    required this.measuredTicksPerSecond,
    required this.totalTicks,
  });

  final bool running;
  final double ticksPerSecondPerStock;
  final int measuredTicksPerSecond;
  final int totalTicks;
}

/// Mock market-data feed: the single source of price data for the app.
///
/// Every symbol has its own [ValueListenable], so a widget that shows one
/// stock rebuilds only when *that* stock ticks. Ticks are produced by a
/// random walk on the NSE tick size (₹0.05), with mild mean reversion and a
/// ±10% circuit band around the reference price.
///
/// The emission loop is driven by elapsed wall-clock time rather than by one
/// timer per tick, so high tick rates (hundreds per second) don't flood the
/// event queue and jitter in timer callbacks doesn't change the average rate.
class MarketFeed {
  MarketFeed({
    double ticksPerSecondPerStock = defaultTickRate,
    Random? random,
    List<Stock> stocks = kStocks,
  })  : _rate = ticksPerSecondPerStock,
        _random = random ?? Random(),
        _symbols = [for (final s in stocks) s.symbol],
        _quotes = {
          for (final s in stocks) s.symbol: ValueNotifier(Quote.initial(s.symbol, s.openPrice)),
        };

  /// Default ticks per second, per stock (≈20 ticks/s across 10 stocks).
  static const double defaultTickRate = 2;

  /// Selectable rates for the debug setting; 5+ per stock is the stress range.
  static const List<double> tickRatePresets = [0.5, 1, 2, 5, 10, 20];

  /// NSE tick size: prices always move in multiples of ₹0.05.
  static const Money tickSize = Money(5);

  /// Prices are kept within ±[circuitPercent]% of the reference price.
  static const int circuitPercent = 10;

  static const _loopInterval = Duration(milliseconds: 16);

  final Random _random;
  final List<String> _symbols;
  final Map<String, ValueNotifier<Quote>> _quotes;

  double _rate;
  Timer? _timer;
  final Stopwatch _clock = Stopwatch();
  int _lastMicros = 0;
  double _pendingTicks = 0;
  int _totalTicks = 0;
  int _ticksThisWindow = 0;
  int _windowStartMicros = 0;
  bool _disposed = false;

  final ValueNotifier<FeedStats> stats = ValueNotifier(
    const FeedStats(running: false, ticksPerSecondPerStock: defaultTickRate, measuredTicksPerSecond: 0, totalTicks: 0),
  );

  List<String> get symbols => List.unmodifiable(_symbols);
  bool get isRunning => _timer != null;
  double get ticksPerSecondPerStock => _rate;

  /// Live quote stream for one symbol.
  ValueListenable<Quote> watch(String symbol) {
    final notifier = _quotes[symbol];
    if (notifier == null) throw ArgumentError.value(symbol, 'symbol', 'Unknown symbol');
    return notifier;
  }

  /// The current quote for [symbol] at this instant.
  Quote quote(String symbol) => watch(symbol).value;

  /// A listenable that fires when any of [symbols] ticks.
  Listenable watchAll(Iterable<String> symbols) => Listenable.merge([for (final s in symbols) watch(s)]);

  void start() {
    if (_disposed || _timer != null) return;
    _clock.start();
    _lastMicros = _clock.elapsedMicroseconds;
    _windowStartMicros = _lastMicros;
    _ticksThisWindow = 0;
    _pendingTicks = 0;
    _timer = Timer.periodic(_loopInterval, (_) => _pump());
    _publishStats(measured: 0);
  }

  /// Stops emitting. Quotes keep their last value.
  void pause() {
    _timer?.cancel();
    _timer = null;
    _clock.stop();
    _publishStats(measured: 0);
  }

  void setTickRate(double ticksPerSecondPerStock) {
    if (ticksPerSecondPerStock <= 0 || !ticksPerSecondPerStock.isFinite) {
      throw ArgumentError.value(ticksPerSecondPerStock, 'ticksPerSecondPerStock', 'Must be positive');
    }
    _rate = ticksPerSecondPerStock;
    _pendingTicks = 0;
    _publishStats(measured: stats.value.measuredTicksPerSecond);
  }

  void _pump() {
    final now = _clock.elapsedMicroseconds;
    final elapsedSeconds = (now - _lastMicros) / Duration.microsecondsPerSecond;
    _lastMicros = now;

    // Cap the catch-up so a long pause (e.g. app suspended) doesn't release a
    // burst of thousands of ticks at once.
    _pendingTicks = min(_pendingTicks + elapsedSeconds * _rate * _symbols.length, _rate * _symbols.length);
    final due = _pendingTicks.floor();
    _pendingTicks -= due;
    for (var i = 0; i < due; i++) {
      tick(_symbols[_random.nextInt(_symbols.length)]);
    }

    if (now - _windowStartMicros >= Duration.microsecondsPerSecond) {
      final measured = (_ticksThisWindow * Duration.microsecondsPerSecond / (now - _windowStartMicros)).round();
      _windowStartMicros = now;
      _ticksThisWindow = 0;
      _publishStats(measured: measured);
    }
  }

  /// Applies one random price move to [symbol]. Public for tests and tooling.
  void tick(String symbol) {
    final notifier = _quotes[symbol];
    if (notifier == null || _disposed) return;
    final current = notifier.value;
    notifier.value = current.next(_nextPrice(current));
    _totalTicks++;
    _ticksThisWindow++;
  }

  /// Sets an exact price (tests / scripted demos). Snaps to the tick size.
  void setPrice(String symbol, Money price) {
    final notifier = _quotes[symbol];
    if (notifier == null) throw ArgumentError.value(symbol, 'symbol', 'Unknown symbol');
    notifier.value = notifier.value.next(_snap(price));
  }

  Money _nextPrice(Quote q) {
    final price = q.ltp.paise;
    final reference = q.prevClose.paise;
    final tick = tickSize.paise;

    // ~0.03% standard deviation per tick, expressed in ticks.
    final sigmaTicks = max(1.0, price * 0.0003 / tick);
    // Gentle pull back toward the reference price keeps the walk bounded.
    final driftTicks = (reference - price) / tick * 0.002;
    var steps = (_gaussian() * sigmaTicks + driftTicks).round();
    if (steps == 0) steps = _random.nextBool() ? 1 : -1;

    final lower = reference * (100 - circuitPercent) ~/ 100;
    final upper = reference * (100 + circuitPercent) ~/ 100;
    final next = (price + steps * tick).clamp(lower, upper);
    return _snap(Money(next));
  }

  Money _snap(Money price) {
    final tick = tickSize.paise;
    final snapped = (price.paise / tick).round() * tick;
    return Money(max(tick, snapped));
  }

  double _gaussian() {
    // Box–Muller transform.
    final u1 = 1 - _random.nextDouble();
    final u2 = _random.nextDouble();
    return sqrt(-2 * log(u1)) * cos(2 * pi * u2);
  }

  void _publishStats({required int measured}) {
    if (_disposed) return;
    stats.value = FeedStats(
      running: isRunning,
      ticksPerSecondPerStock: _rate,
      measuredTicksPerSecond: measured,
      totalTicks: _totalTicks,
    );
  }

  void dispose() {
    pause();
    _disposed = true;
    for (final n in _quotes.values) {
      n.dispose();
    }
    stats.dispose();
  }
}
