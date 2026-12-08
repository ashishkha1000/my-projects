import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/storage.dart';
import 'package:trading_app/features/watchlist/watchlist_controller.dart';
import 'package:trading_app/features/watchlist/watchlist_repository.dart';

void main() {
  test('create, rename, add, reorder, remove, delete and persist', () {
    final store = InMemoryStore();
    final c = WatchlistController(WatchlistRepository(store));
    final w = c.create('Momentum');
    expect(() => c.create('momentum'), throwsA(isA<WatchlistException>()));
    expect(() => c.create('  '), throwsA(isA<WatchlistException>()));
    c.rename(w.id, 'Swing');
    c.addSymbol(w.id, 'TCS');
    c.addSymbol(w.id, 'ITC');
    c.addSymbol(w.id, 'LT');
    c.reorder(w.id, 2, 0); // LT to top
    c.removeSymbol(w.id, 'ITC');

    final restored = WatchlistController(WatchlistRepository(store));
    final r = restored.watchlists.firstWhere((x) => x.id == w.id);
    expect(r.name, 'Swing');
    expect(r.symbols, ['LT', 'TCS']);

    restored.delete(w.id);
    expect(WatchlistController(WatchlistRepository(store)).watchlists.any((x) => x.id == w.id), isFalse);
  });
}
