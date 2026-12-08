import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../widgets/live_quote.dart';
import '../settings/settings_screen.dart';
import '../trading/models.dart';
import '../trading/order_ticket_screen.dart';

/// All 10 stocks with day range — the whole feed at a glance.
class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final symbols = AppScope.of(context).feed.symbols;
    return Scaffold(
      appBar: AppBar(title: const Text('Market'), actions: const [SettingsButton()]),
      body: Column(
        children: [
          const Padding(padding: EdgeInsets.fromLTRB(12, 4, 12, 8), child: FeedStatsCard()),
          Expanded(
            child: ListView.separated(
              itemCount: symbols.length,
              separatorBuilder: (_, __) => const Divider(height: 1, indent: 16, color: MarketColors.divider),
              itemBuilder: (context, i) => QuoteRow(
                key: ValueKey(symbols[i]),
                symbol: symbols[i],
                showRange: true,
                onTap: () => openOrderTicket(context, symbol: symbols[i], side: OrderSide.buy),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
