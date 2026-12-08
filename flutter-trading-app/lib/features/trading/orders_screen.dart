import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../core/money.dart';
import '../../widgets/common.dart';
import 'models.dart';

/// Order history, newest first, plus the wallet balance.
class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final portfolio = AppScope.of(context).portfolio;
    final time = DateFormat('d MMM, HH:mm:ss');
    return Scaffold(
      appBar: AppBar(title: const Text('Orders')),
      body: ListenableBuilder(
        listenable: portfolio,
        builder: (context, _) {
          final orders = portfolio.orders;
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.account_balance_wallet_outlined),
                  title: const Text('Available balance'),
                  trailing: Text(portfolio.balance.format(),
                      key: const Key('wallet-balance'),
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, fontFeatures: kTabular)),
                ),
              ),
            ),
            Expanded(
              child: orders.isEmpty
                  ? const EmptyState(
                      icon: Icons.receipt_long_outlined,
                      title: 'No orders yet',
                      message: 'Orders you place from a watchlist or holding appear here.')
                  : ListView.separated(
                      itemCount: orders.length,
                      separatorBuilder: (_, __) => const Divider(height: 1, indent: 16),
                      itemBuilder: (context, i) {
                        final o = orders[i];
                        final color = o.side == OrderSide.buy ? MarketColors.up : MarketColors.down;
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: color.withOpacity(0.15),
                            child: Text(o.side == OrderSide.buy ? 'B' : 'S',
                                style: TextStyle(color: color, fontWeight: FontWeight.w700)),
                          ),
                          title: Text('${o.symbol}  ·  ${formatQty(o.quantity)} @ ${o.price.toPlainString()}'),
                          subtitle: Text(time.format(o.executedAt), style: const TextStyle(color: MarketColors.muted)),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(o.value.format(), style: const TextStyle(fontFeatures: kTabular)),
                              if (o.realizedPnl != null)
                                Text(o.realizedPnl!.formatSigned(),
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontFeatures: kTabular,
                                        color: MarketColors.forSign(o.realizedPnl!.sign))),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ]);
        },
      ),
    );
  }
}
