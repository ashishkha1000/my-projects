import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money.dart';
import 'package:trading_app/features/trading/models.dart';
import 'package:trading_app/features/trading/order_validation.dart';

void main() {
  test('rejects empty, negative, fractional, zero and junk quantities', () {
    for (final bad in ['', '-1', '1.5', '0', '00', 'abc', '1e3', '100001']) {
      expect(parseQuantity(bad).isValid, isFalse, reason: bad);
    }
    expect(parseQuantity(' 25 ').quantity, 25);
  });

  test('funds and holdings checks', () {
    expect(
        checkFunds(
            side: OrderSide.buy,
            quantity: 10,
            price: const Money(10000),
            balance: const Money(100000),
            heldQuantity: 0),
        isNull);
    expect(
        checkFunds(
            side: OrderSide.buy,
            quantity: 11,
            price: const Money(10000),
            balance: const Money(100000),
            heldQuantity: 0),
        contains('Insufficient'));
    expect(checkFunds(side: OrderSide.sell, quantity: 1, price: const Money(1), balance: Money.zero, heldQuantity: 0),
        isNotNull);
    expect(checkFunds(side: OrderSide.sell, quantity: 6, price: const Money(1), balance: Money.zero, heldQuantity: 5),
        contains('at most 5'));
    expect(checkFunds(side: OrderSide.sell, quantity: 5, price: const Money(1), balance: Money.zero, heldQuantity: 5),
        isNull);
  });
}
