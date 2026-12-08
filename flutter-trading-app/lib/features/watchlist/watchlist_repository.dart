import 'package:flutter/foundation.dart';

import '../../core/stocks.dart';
import '../../core/storage.dart';
import 'watchlist.dart';

/// Loads and saves watchlists. Sanitises persisted data on the way in.
class WatchlistRepository {
  WatchlistRepository(this._store);

  static const _key = 'watchlists.v1';

  final KeyValueStore _store;

  /// Returns the saved watchlists, or `null` if nothing has been saved yet.
  List<Watchlist>? load() {
    final json = _store.readJson(_key);
    if (json is! List) return null;
    final result = <Watchlist>[];
    for (final item in json) {
      try {
        final wl = Watchlist.fromJson(Map<String, dynamic>.from(item as Map));
        // Drop unknown or duplicate symbols that could come from an older build.
        final clean = <String>[];
        for (final s in wl.symbols) {
          if (isKnownSymbol(s) && !clean.contains(s)) clean.add(s);
        }
        result.add(wl.copyWith(symbols: clean));
      } catch (e) {
        debugPrint('Skipping malformed watchlist: $e');
      }
    }
    return result;
  }

  Future<void> save(List<Watchlist> watchlists) => _store.writeJson(_key, [for (final w in watchlists) w.toJson()]);
}
