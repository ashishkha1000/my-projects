import 'package:flutter/foundation.dart';

import '../../core/stocks.dart';
import 'watchlist.dart';
import 'watchlist_repository.dart';

/// Thrown for invalid watchlist operations (shown to the user as-is).
class WatchlistException implements Exception {
  const WatchlistException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Owns the user's watchlists. Every mutation is persisted immediately.
///
/// Watchlists only hold symbols; prices are never copied in. Rows read live
/// quotes from the market feed by symbol, which is what keeps a reordered row
/// bound to the right price and makes two lists with the same stock agree.
class WatchlistController extends ChangeNotifier {
  WatchlistController(this._repository) {
    _watchlists = _repository.load() ?? _defaults();
    if (_watchlists.isNotEmpty) _selectedId = _watchlists.first.id;
  }

  static const int maxNameLength = 24;

  final WatchlistRepository _repository;
  late List<Watchlist> _watchlists;
  String? _selectedId;
  int _idSeed = DateTime.now().microsecondsSinceEpoch;

  List<Watchlist> get watchlists => List.unmodifiable(_watchlists);

  Watchlist? get selected {
    for (final w in _watchlists) {
      if (w.id == _selectedId) return w;
    }
    return _watchlists.isEmpty ? null : _watchlists.first;
  }

  void select(String id) {
    if (_selectedId == id) return;
    _selectedId = id;
    notifyListeners();
  }

  Watchlist create(String name) {
    final clean = _validateName(name);
    final wl = Watchlist(id: 'wl${_idSeed++}', name: clean, symbols: const []);
    _watchlists = [..._watchlists, wl];
    _selectedId = wl.id;
    _commit();
    return wl;
  }

  void rename(String id, String name) {
    final clean = _validateName(name, ignoreId: id);
    _replace(id, (w) => w.copyWith(name: clean));
  }

  void delete(String id) {
    final index = _watchlists.indexWhere((w) => w.id == id);
    if (index < 0) return;
    _watchlists = [..._watchlists]..removeAt(index);
    if (_selectedId == id) {
      _selectedId = _watchlists.isEmpty ? null : _watchlists[index.clamp(0, _watchlists.length - 1)].id;
    }
    _commit();
  }

  /// Makes the watchlist contain exactly [symbols]: keeps the existing order
  /// for symbols already present and appends new ones in picker order.
  void setSymbols(String id, Iterable<String> symbols) {
    final wanted = symbols.where(isKnownSymbol).toSet();
    _replace(id, (w) {
      final kept = w.symbols.where(wanted.contains).toList();
      final added = kStocks.map((s) => s.symbol).where((s) => wanted.contains(s) && !kept.contains(s));
      return w.copyWith(symbols: [...kept, ...added]);
    });
  }

  void addSymbol(String id, String symbol) {
    if (!isKnownSymbol(symbol)) throw WatchlistException('Unknown stock $symbol');
    _replace(id, (w) => w.symbols.contains(symbol) ? w : w.copyWith(symbols: [...w.symbols, symbol]));
  }

  void removeSymbol(String id, String symbol) =>
      _replace(id, (w) => w.copyWith(symbols: w.symbols.where((s) => s != symbol).toList()));

  /// Moves an item, using [ReorderableListView]'s index convention
  /// (`newIndex` is the position *before* the item is removed).
  void reorder(String id, int oldIndex, int newIndex) {
    _replace(id, (w) {
      if (oldIndex < 0 || oldIndex >= w.symbols.length) return w;
      final list = [...w.symbols];
      final item = list.removeAt(oldIndex);
      if (newIndex > oldIndex) newIndex -= 1;
      list.insert(newIndex.clamp(0, list.length), item);
      return w.copyWith(symbols: list);
    });
  }

  String _validateName(String name, {String? ignoreId}) {
    final clean = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.isEmpty) throw const WatchlistException('Name cannot be empty');
    if (clean.length > maxNameLength) {
      throw const WatchlistException('Name must be $maxNameLength characters or fewer');
    }
    final taken = _watchlists.any((w) => w.id != ignoreId && w.name.toLowerCase() == clean.toLowerCase());
    if (taken) throw WatchlistException('A watchlist named "$clean" already exists');
    return clean;
  }

  void _replace(String id, Watchlist Function(Watchlist) update) {
    final index = _watchlists.indexWhere((w) => w.id == id);
    if (index < 0) throw const WatchlistException('Watchlist not found');
    final updated = update(_watchlists[index]);
    if (identical(updated, _watchlists[index])) return;
    _watchlists = [..._watchlists]..[index] = updated;
    _commit();
  }

  void _commit() {
    notifyListeners();
    _repository.save(_watchlists);
  }

  List<Watchlist> _defaults() => [
        Watchlist(
          id: 'wl${_idSeed++}',
          name: 'Banking',
          symbols: const ['HDFCBANK', 'ICICIBANK', 'SBIN', 'AXISBANK'],
        ),
        Watchlist(
          id: 'wl${_idSeed++}',
          name: 'Tech & Others',
          symbols: const ['TCS', 'INFY', 'RELIANCE', 'HDFCBANK'],
        ),
      ];
}
