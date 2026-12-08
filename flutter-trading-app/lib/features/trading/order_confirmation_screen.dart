import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/theme.dart';
import '../../core/money.dart';
import 'models.dart';

class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final color = order.side == OrderSide.buy ? MarketColors.up : MarketColors.down;
    return Scaffold(
      appBar: AppBar(title: const Text('Order placed'), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 12),
          Icon(Icons.check_circle, size: 72, color: color),
          const SizedBox(height: 12),
          Text('${order.side.label} order executed',
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(order.id, textAlign: TextAlign.center, style: const TextStyle(color: MarketColors.muted)),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                _row('Stock', order.symbol),
                _row('Side', order.side.label, color: color),
                _row('Quantity', formatQty(order.quantity)),
                _row('Fill price', order.price.format()),
                const Divider(height: 24),
                _row('Order value', order.value.format(), bold: true),
                if (order.realizedPnl != null)
                  _row('Realised P&L', order.realizedPnl!.formatSigned(),
                      color: MarketColors.forSign(order.realizedPnl!.sign)),
                _row('Balance after', order.balanceAfter.format()),
                _row('Time', DateFormat('d MMM yyyy, HH:mm:ss').format(order.executedAt)),
              ]),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('confirmation-done'),
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {Color? color, bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Text(label, style: const TextStyle(color: MarketColors.muted)),
          const Spacer(),
          Text(value,
              style: TextStyle(
                  color: color, fontFeatures: kTabular, fontWeight: bold ? FontWeight.w700 : FontWeight.w500)),
        ]),
      );
}
