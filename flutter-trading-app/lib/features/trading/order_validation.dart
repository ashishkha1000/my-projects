import '../../core/money.dart';
import 'models.dart';

/// Largest quantity accepted in a single order (keeps values well inside int range).
const int kMaxOrderQuantity = 100000;

/// Result of parsing the quantity field.
class QuantityResult {
  const QuantityResult.valid(int this.quantity) : error = null;
  const QuantityResult.invalid(String this.error) : quantity = null;

  final int? quantity;
  final String? error;
  bool get isValid => error == null;
}

/// Parses user-typed quantity. Only whole, positive numbers are accepted.
QuantityResult parseQuantity(String raw) {
  final text = raw.trim();
  if (text.isEmpty) return const QuantityResult.invalid('Enter a quantity');
  if (text.startsWith('-')) return const QuantityResult.invalid('Quantity cannot be negative');
  if (text.contains('.') || text.contains(',')) {
    return const QuantityResult.invalid('Quantity must be a whole number of shares');
  }
  if (!RegExp(r'^\d+$').hasMatch(text)) return const QuantityResult.invalid('Enter numbers only');
  if (text.length > 9) return QuantityResult.invalid('Maximum ${formatQty(kMaxOrderQuantity)} shares per order');
  final qty = int.parse(text);
  if (qty == 0) return const QuantityResult.invalid('Quantity must be at least 1');
  if (qty > kMaxOrderQuantity) {
    return QuantityResult.invalid('Maximum ${formatQty(kMaxOrderQuantity)} shares per order');
  }
  return QuantityResult.valid(qty);
}

/// Checks an order against the wallet and holdings at a given price.
/// Returns a user-facing error, or null when the order can be placed.
String? checkFunds({
  required OrderSide side,
  required int quantity,
  required Money price,
  required Money balance,
  required int heldQuantity,
}) {
  switch (side) {
    case OrderSide.buy:
      final value = price.times(quantity);
      if (value > balance) {
        return 'Insufficient balance: order value ${value.format()} exceeds available ${balance.format()}';
      }
      return null;
    case OrderSide.sell:
      if (heldQuantity == 0) return 'You don\'t hold any shares of this stock';
      if (quantity > heldQuantity) {
        return 'You can sell at most ${formatQty(heldQuantity)} share${heldQuantity == 1 ? '' : 's'}';
      }
      return null;
  }
}
