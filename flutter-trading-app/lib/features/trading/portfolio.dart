import 'package:flutter/foundation.dart';

import '../../core/money.dart';
import '../../core/stocks.dart';
import '../../core/storage.dart';
import '../../market/market_feed.dart';
import 'models.dart';
import 'order_validation.dart';

/// Thrown when an order can't be executed. [message] is user-facing.
class OrderRejected implements Exception {
  const OrderRejected(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Wallet, holdings and order history, persisted together as one document so
/// a crash can never leave the balance and holdings out of step.
class Portfolio extends ChangeNotifier {
  Portfolio(this._store, this._feed, {DateTime Function()? clock}) : _now = clock ?? DateTime.now {
    _load();
  }

  static const _key = 'portfolio.v1';

  /// Starting wallet balance for a new account: ₹10,00,000.00.
  static const Money startingBalance = Money(100000000);

  final KeyValueStore _store;
  final MarketFeed _feed;
  final DateTime Function() _now;

  Money _balance = startingBalance;
  final Map<String, Holding> _holdings = {};
  final List<Order> _orders = [];
  int _orderSeq = 0;

  Money get balance => _balance;

  /// Holdings in the order they were first bought.
  List<Holding> get holdings => List.unmodifiable(_holdings.values);
  Holding? holdingOf(String symbol) => _holdings[symbol];
  int heldQuantity(String symbol) => _holdings[symbol]?.quantity ?? 0;

  /// Newest first.
  List<Order> get orders => List.unmodifiable(_orders);

  /// Executes a market order at the feed's LTP at this exact moment.
  Order placeMarketOrder({required String symbol, required OrderSide side, required int quantity}) {
    if (!isKnownSymbol(symbol)) throw OrderRejected('Unknown stock $symbol');
    if (quantity <= 0 || quantity > kMaxOrderQuantity) throw const OrderRejected('Invalid quantity');

    final price = _feed.quote(symbol).ltp;
    final problem = checkFunds(
      side: side,
      quantity: quantity,
      price: price,
      balance: _balance,
      heldQuantity: heldQuantity(symbol),
    );
    if (problem != null) throw OrderRejected(problem);

    final value = price.times(quantity);
    Money? realized;
    switch (side) {
      case OrderSide.buy:
        _balance -= value;
        final existing = _holdings[symbol];
        _holdings[symbol] = Holding(
          symbol: symbol,
          quantity: (existing?.quantity ?? 0) + quantity,
          invested: (existing?.invested ?? Money.zero) + value,
        );
      case OrderSide.sell:
        final existing = _holdings[symbol]!;
        // Remove the sold shares' share of the cost basis; the remaining
        // shares keep the same average price.
        final costSold = quantity == existing.quantity
            ? existing.invested
            : existing.invested.proportion(quantity, existing.quantity);
        realized = value - costSold;
        _balance += value;
        final remaining = existing.quantity - quantity;
        if (remaining == 0) {
          _holdings.remove(symbol);
        } else {
          _holdings[symbol] = Holding(symbol: symbol, quantity: remaining, invested: existing.invested - costSold);
        }
    }

    final now = _now();
    final order = Order(
      id: 'ORD-${now.millisecondsSinceEpoch.toString().substring(5)}-${++_orderSeq}',
      symbol: symbol,
      side: side,
      quantity: quantity,
      price: price,
      executedAt: now,
      balanceAfter: _balance,
      realizedPnl: realized,
    );
    _orders.insert(0, order);
    _save();
    notifyListeners();
    return order;
  }

  /// Clears holdings and orders and restores the starting balance.
  void reset() {
    _balance = startingBalance;
    _holdings.clear();
    _orders.clear();
    _save();
    notifyListeners();
  }

  void _load() {
    final json = _store.readJson(_key);
    if (json is! Map) return;
    try {
      final balance = Money(json['balance'] as int);
      final holdings = [
        for (final h in json['holdings'] as List) Holding.fromJson(Map<String, dynamic>.from(h as Map)),
      ];
      final orders = [
        for (final o in json['orders'] as List) Order.fromJson(Map<String, dynamic>.from(o as Map)),
      ];
      _balance = balance;
      for (final h in holdings) {
        if (isKnownSymbol(h.symbol) && h.quantity > 0) _holdings[h.symbol] = h;
      }
      _orders.addAll(orders);
    } catch (e) {
      // Leave the fresh-account defaults in place rather than crash.
      debugPrint('Could not restore portfolio: $e');
    }
  }

  void _save() => _store.writeJson(_key, {
        'balance': _balance.paise,
        'holdings': [for (final h in _holdings.values) h.toJson()],
        'orders': [for (final o in _orders) o.toJson()],
      });
}
