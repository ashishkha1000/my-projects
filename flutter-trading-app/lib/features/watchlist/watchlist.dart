import 'package:flutter/foundation.dart';

/// A named, ordered list of stock symbols.
@immutable
class Watchlist {
  const Watchlist({required this.id, required this.name, required this.symbols});

  final String id;
  final String name;

  /// Unique symbols, in the user's display order.
  final List<String> symbols;

  Watchlist copyWith({String? name, List<String>? symbols}) =>
      Watchlist(id: id, name: name ?? this.name, symbols: List.unmodifiable(symbols ?? this.symbols));

  Map<String, Object> toJson() => {'id': id, 'name': name, 'symbols': symbols};

  static Watchlist fromJson(Map<String, dynamic> json) => Watchlist(
        id: json['id'] as String,
        name: json['name'] as String,
        symbols: List.unmodifiable((json['symbols'] as List).cast<String>()),
      );
}
