import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

/// An exact amount of Indian Rupees, stored as an integer number of paise.
///
/// All money arithmetic in the app goes through this type so that no
/// floating-point value is ever used to compute a balance, an order value or
/// a P&L. Doubles are only produced for display-only ratios (percentages).
@immutable
class Money implements Comparable<Money> {
  const Money(this.paise);

  /// Integer paise (1 rupee = 100 paise).
  final int paise;

  static const zero = Money(0);

  /// Builds an amount from whole rupees and paise, e.g. `Money.of(1452, 30)`.
  factory Money.of(int rupees, [int paise = 0]) => Money(rupees * 100 + paise);

  /// Parses a decimal rupee string such as `"1452.3"` or `"-12.05"` exactly.
  ///
  /// Throws [FormatException] for anything that is not a plain decimal with at
  /// most two fractional digits.
  factory Money.parse(String input) {
    final s = input.trim();
    final match = RegExp(r'^(-)?(\d+)(?:\.(\d{1,2}))?$').firstMatch(s);
    if (match == null) throw FormatException('Not a valid amount', input);
    final negative = match.group(1) != null;
    final rupees = int.parse(match.group(2)!);
    final fraction = (match.group(3) ?? '').padRight(2, '0');
    final value = rupees * 100 + int.parse(fraction);
    return Money(negative ? -value : value);
  }

  Money operator +(Money other) => Money(paise + other.paise);
  Money operator -(Money other) => Money(paise - other.paise);
  Money operator -() => Money(-paise);

  /// Exact multiplication by a whole quantity (e.g. shares × price).
  Money times(int quantity) => Money(paise * quantity);

  /// `this × numerator / denominator`, rounded half away from zero to the paisa.
  ///
  /// Used for proportional cost when partially selling a holding, and for
  /// average prices. [denominator] must be positive.
  Money proportion(int numerator, int denominator) {
    assert(denominator > 0);
    return Money(_divRound(paise * numerator, denominator));
  }

  /// Average per unit, rounded to the paisa.
  Money dividedBy(int count) => proportion(1, count);

  bool get isNegative => paise < 0;
  bool get isPositive => paise > 0;
  bool get isZero => paise == 0;
  int get sign => paise.sign;

  bool operator <(Money other) => paise < other.paise;
  bool operator <=(Money other) => paise <= other.paise;
  bool operator >(Money other) => paise > other.paise;
  bool operator >=(Money other) => paise >= other.paise;

  /// Percentage of [base] that this amount represents. Display only.
  double percentOf(Money base) => base.isZero ? 0 : paise * 100 / base.paise;

  @override
  int compareTo(Money other) => paise.compareTo(other.paise);

  @override
  bool operator ==(Object other) => other is Money && other.paise == paise;

  @override
  int get hashCode => paise.hashCode;

  static final _grouping = NumberFormat.decimalPattern('en_IN');

  /// `1,23,456.70` – Indian digit grouping, always two decimals, no symbol.
  String toPlainString() {
    final abs = paise.abs();
    final rupees = _grouping.format(abs ~/ 100);
    final fraction = (abs % 100).toString().padLeft(2, '0');
    return '${paise < 0 ? '-' : ''}$rupees.$fraction';
  }

  /// `₹1,23,456.70` (or `-₹…` when negative).
  String format() => paise < 0 ? '-₹${(-this).toPlainString()}' : '₹${toPlainString()}';

  /// `+₹12.30` / `-₹12.30` / `₹0.00`, used for changes and P&L.
  String formatSigned() => paise > 0 ? '+${format()}' : format();

  /// Plain decimal string, suitable for persistence (`"1452.30"`).
  String toDecimalString() => toPlainString().replaceAll(',', '');

  @override
  String toString() => format();

  /// Integer division rounded half away from zero.
  static int _divRound(int numerator, int denominator) {
    final q = numerator ~/ denominator;
    final r = numerator.remainder(denominator);
    if (r.abs() * 2 >= denominator.abs()) {
      return q + ((numerator < 0) != (denominator < 0) ? -1 : 1);
    }
    return q;
  }
}

/// `+1.23%` / `-0.40%` / `0.00%`.
String formatPercent(double value) {
  final rounded = double.parse(value.toStringAsFixed(2));
  if (rounded == 0) return '0.00%';
  return '${rounded > 0 ? '+' : ''}${rounded.toStringAsFixed(2)}%';
}

final _qtyFormat = NumberFormat.decimalPattern('en_IN');

/// `1,250` – whole share quantities.
String formatQty(int qty) => _qtyFormat.format(qty);
