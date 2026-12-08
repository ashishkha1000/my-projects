import '../../core/storage.dart';
import '../../market/market_feed.dart';

/// Persists the debug tick-rate setting and applies it to the feed.
class FeedSettings {
  FeedSettings(this._store, this._feed) {
    final saved = double.tryParse(_store.read(_key) ?? '');
    if (saved != null && saved > 0 && saved <= 50) _feed.setTickRate(saved);
  }

  static const _key = 'feed.ticksPerSecondPerStock';

  final KeyValueStore _store;
  final MarketFeed _feed;

  double get tickRate => _feed.ticksPerSecondPerStock;

  void setTickRate(double ticksPerSecondPerStock) {
    _feed.setTickRate(ticksPerSecondPerStock);
    _store.write(_key, ticksPerSecondPerStock.toString());
  }
}
