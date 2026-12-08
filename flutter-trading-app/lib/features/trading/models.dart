import 'package:flutter/foundation.dart';

import '../../core/money.dart';

enum OrderSide {
  buy('BUY'),
  sell('SELL');

  const OrderSide(this.label);
  final String label;
}

/// A position in one stock. Cost is tracked as the exact total invested,
/// so the average price never accumulates rounding error.
@immutable
class Holding {
  const Holding({required this.symbol, required this.quantity, required this.invested});

  final String symbol;
  final int quantity;

  /// Total cost basis of the shares currently held.
  final Money invested;

  /// Average cost per share, rounded to the paisa for display.
  Money get averagePrice => invested.dividedBy(quantity);

  Money currentValue(Money ltp) => ltp.times(quantity);
  Money pnl(Money ltp) => currentValue(ltp) - invested;
  double pnlPercent(Money ltp) => pnl(ltp).percentOf(invested);

  Map<String, Object> toJson() => {'symbol': symbol, 'qty': quantity, 'invested': invested.paise};

  static Holding fromJson(Map<String, dynamic> j) =>
      Holding(symbol: j['symbol'] as String, quantity: j['qty'] as int, invested: Money(j['invested'] as int));
}

/// An executed (filled) market order.
@immutable
class Order {
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.price,
    required this.executedAt,
    required this.balanceAfter,
    this.realizedPnl,
  });

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;

  /// Fill price: the LTP at the moment of submission.
  final Money price;
  final DateTime executedAt;
  final Money balanceAfter;

  /// Profit or loss booked by a sell order (null for buys).
  final Money? realizedPnl;

  Money get value => price.times(quantity);

  Map<String, Object?> toJson() => {
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'qty': quantity,
        'price': price.paise,
        'at': executedAt.toIso8601String(),
        'balanceAfter': balanceAfter.paise,
        'realizedPnl': realizedPnl?.paise,
      };

  static Order fromJson(Map<String, dynamic> j) => Order(
        id: j['id'] as String,
        symbol: j['symbol'] as String,
        side: OrderSide.values.byName(j['side'] as String),
        quantity: j['qty'] as int,
        price: Money(j['price'] as int),
        executedAt: DateTime.parse(j['at'] as String),
        balanceAfter: Money(j['balanceAfter'] as int),
        realizedPnl: j['realizedPnl'] == null ? null : Money(j['realizedPnl'] as int),
      );
}
