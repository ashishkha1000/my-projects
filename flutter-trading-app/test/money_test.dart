import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money.dart';

void main() {
  test('parse and format use exact paise', () {
    expect(Money.parse('1452.3').paise, 145230);
    expect(Money.parse('0.1').paise + Money.parse('0.2').paise, 30); // no 0.30000000000000004
    expect(const Money(12345678).format(), '₹1,23,456.78');
    expect(const Money(-5).format(), '-₹0.05');
    expect(const Money(1230).formatSigned(), '+₹12.30');
  });

  test('times and proportion are exact / round half away from zero', () {
    expect(const Money(145235).times(3).paise, 435705);
    expect(const Money(100).proportion(1, 3).paise, 33);
    expect(const Money(5).proportion(1, 2).paise, 3);
    expect(const Money(-5).proportion(1, 2).paise, -3);
  });

  test('percent formatting', () {
    expect(formatPercent(1.234), '+1.23%');
    expect(formatPercent(-0.004), '0.00%');
    expect(const Money(50).percentOf(const Money(1000)), 5);
  });
}
