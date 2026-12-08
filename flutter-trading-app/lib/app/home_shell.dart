import 'package:flutter/material.dart';

import '../features/holdings/holdings_screen.dart';
import '../features/market/market_screen.dart';
import '../features/trading/orders_screen.dart';
import '../features/watchlist/watchlist_screen.dart';

/// Bottom-navigation shell. Tabs live in an [IndexedStack] so each keeps its
/// scroll position; their live rows read the current quote whenever they
/// rebuild, so returning to a tab never shows stale prices.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _pages = [WatchlistScreen(), MarketScreen(), HoldingsScreen(), OrdersScreen()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          for (var i = 0; i < _pages.length; i++)
            // Offstage tabs stop painting but keep listening, which is cheap
            // because each row only listens to its own symbol.
            TickerMode(enabled: i == _index, child: _pages[i]),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.list_alt_outlined), selectedIcon: Icon(Icons.list_alt), label: 'Watchlist'),
          NavigationDestination(icon: Icon(Icons.show_chart), label: 'Markets'),
          NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet),
              label: 'Holdings'),
          NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: 'Orders'),
        ],
      ),
    );
  }
}
