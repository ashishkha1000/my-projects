import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../core/money.dart';
import '../../widgets/common.dart';
import '../../widgets/live_quote.dart';
import '../../widgets/throttled_semantics.dart';
import '../trading/models.dart';
import '../trading/order_ticket_screen.dart';
import '../trading/portfolio.dart';

enum HoldingSort {
  pnl('P&L (high → low)'),
  symbol('Symbol (A → Z)'),
  value('Current value (high → low)');

  const HoldingSort(this.label);
  final String label;
}

/// Totals over a set of holdings at the given prices. The summary card and
/// the rows use the same per-holding maths, so the totals always equal the
/// sum of the rows.
class HoldingsTotals {
  HoldingsTotals(List<Holding> holdings, Money Function(String) ltp)
      : invested = holdings.fold(Money.zero, (a, h) => a + h.invested),
        current = holdings.fold(Money.zero, (a, h) => a + h.currentValue(ltp(h.symbol)));

  final Money invested;
  final Money current;
  Money get pnl => current - invested;
  double get pnlPercent => pnl.percentOf(invested);
}

/// Sorts holdings for display; ties fall back to symbol for a stable order.
List<Holding> sortHoldings(List<Holding> holdings, HoldingSort sort, Money Function(String) ltp) {
  int bySymbol(Holding a, Holding b) => a.symbol.compareTo(b.symbol);
  final list = [...holdings];
  switch (sort) {
    case HoldingSort.symbol:
      list.sort(bySymbol);
    case HoldingSort.pnl:
      list.sort((a, b) {
        final c = b.pnl(ltp(b.symbol)).compareTo(a.pnl(ltp(a.symbol)));
        return c != 0 ? c : bySymbol(a, b);
      });
    case HoldingSort.value:
      list.sort((a, b) {
        final c = b.currentValue(ltp(b.symbol)).compareTo(a.currentValue(ltp(a.symbol)));
        return c != 0 ? c : bySymbol(a, b);
      });
  }
  return list;
}

class HoldingsScreen extends StatefulWidget {
  const HoldingsScreen({super.key});

  @override
  State<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends State<HoldingsScreen> {
  HoldingSort _sort = HoldingSort.pnl;
  List<String> _order = const [];
  Listenable? _prices;
  Portfolio? _portfolio;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_portfolio == null) {
      _portfolio = AppScope.of(context).portfolio..addListener(_onPortfolio);
      _onPortfolio();
    }
  }

  @override
  void dispose() {
    _prices?.removeListener(_resort);
    _portfolio?.removeListener(_onPortfolio);
    super.dispose();
  }

  /// Holdings changed: listen to exactly the held symbols' prices.
  void _onPortfolio() {
    final scope = AppScope.of(context);
    _prices?.removeListener(_resort);
    _prices = scope.feed.watchAll(scope.portfolio.holdings.map((h) => h.symbol));
    _prices!.addListener(_resort);
    setState(() => _order = _computeOrder());
  }

  List<String> _computeOrder() {
    final scope = AppScope.of(context);
    return [
      for (final h in sortHoldings(scope.portfolio.holdings, _sort, (s) => scope.feed.quote(s).ltp)) h.symbol,
    ];
  }

  /// On a tick, rebuild the list only if the row order actually changed;
  /// otherwise each row updates itself.
  void _resort() {
    final next = _computeOrder();
    if (!_sameOrder(next, _order)) setState(() => _order = next);
  }

  static bool _sameOrder(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final portfolio = scope.portfolio;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Holdings'),
        actions: [
          PopupMenuButton<HoldingSort>(
            key: const Key('sort-menu'),
            tooltip: 'Sort',
            icon: const Icon(Icons.sort),
            initialValue: _sort,
            onSelected: (s) => setState(() {
              _sort = s;
              _order = _computeOrder();
            }),
            itemBuilder: (_) => [for (final s in HoldingSort.values) PopupMenuItem(value: s, child: Text(s.label))],
          ),
        ],
      ),
      body: _order.isEmpty
          ? const EmptyState(
              icon: Icons.pie_chart_outline,
              title: 'No holdings yet',
              message: 'Buy a stock from your watchlist and it will show up here with live P&L.')
          : Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                child: ThrottledSemantics(
                  listenable: _prices!,
                  label: () {
                    final t = HoldingsTotals(portfolio.holdings, (s) => scope.feed.quote(s).ltp);
                    return 'Invested ${t.invested.format()}, current value ${t.current.format()}, '
                        'total P and L ${t.pnl.formatSigned()}';
                  },
                  child: ListenableBuilder(
                    listenable: _prices!,
                    builder: (context, _) =>
                        _SummaryCard(totals: HoldingsTotals(portfolio.holdings, (s) => scope.feed.quote(s).ltp)),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
                child: Row(children: [
                  Text('${_order.length} stocks', style: const TextStyle(color: MarketColors.muted)),
                  const Spacer(),
                  Text('Sorted by ${_sort.label}', style: const TextStyle(color: MarketColors.muted, fontSize: 12)),
                ]),
              ),
              Expanded(
                child: ListView.separated(
                  itemCount: _order.length,
                  separatorBuilder: (_, __) => const Divider(height: 1, indent: 16),
                  itemBuilder: (context, i) {
                    final h = portfolio.holdingOf(_order[i])!;
                    return _HoldingRow(
                      key: ValueKey(h.symbol),
                      holding: h,
                      onTap: () => openOrderTicket(context, symbol: h.symbol, side: OrderSide.sell),
                    );
                  },
                ),
              ),
            ]),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.totals});
  final HoldingsTotals totals;

  @override
  Widget build(BuildContext context) {
    final color = MarketColors.forSign(totals.pnl.sign);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Row(children: [
            Expanded(child: _kv('Invested', totals.invested.format(), key: const Key('sum-invested'))),
            Expanded(
                child: _kv('Current value', totals.current.format(),
                    key: const Key('sum-current'), align: CrossAxisAlignment.end)),
          ]),
          const Divider(height: 24),
          Row(children: [
            const Text('Total P&L', style: TextStyle(color: MarketColors.muted)),
            const Spacer(),
            Text('${totals.pnl.formatSigned()}  (${formatPercent(totals.pnlPercent)})',
                key: const Key('sum-pnl'),
                style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 16, fontFeatures: kTabular)),
          ]),
        ]),
      ),
    );
  }

  Widget _kv(String k, String v, {Key? key, CrossAxisAlignment align = CrossAxisAlignment.start}) => Column(
        crossAxisAlignment: align,
        children: [
          Text(k, style: const TextStyle(color: MarketColors.muted, fontSize: 12)),
          const SizedBox(height: 2),
          Text(v, key: key, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, fontFeatures: kTabular)),
        ],
      );
}

class _HoldingRow extends StatelessWidget {
  const _HoldingRow({super.key, required this.holding, required this.onTap});
  final Holding holding;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final h = holding;
    const muted = TextStyle(color: MarketColors.muted, fontSize: 12, fontFeatures: kTabular);
    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: LiveQuoteSemantics(
          symbol: h.symbol,
          describe: (q) => '${h.symbol}, ${h.quantity} shares, value ${h.currentValue(q.ltp).format()}, '
              'P and L ${h.pnl(q.ltp).formatSigned()}',
          child: LiveQuoteBuilder(
            symbol: h.symbol,
            flashDuration: const Duration(milliseconds: 450),
            builder: (context, q, flash) {
              final pnl = h.pnl(q.ltp);
              final color = MarketColors.forSign(pnl.sign);
              return AnimatedBuilder(
                animation: flash,
                builder: (context, child) => ColoredBox(color: flashColor(q, flash.value * 0.6), child: child),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Column(children: [
                    Row(children: [
                      Text(h.symbol, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const Spacer(),
                      Text(pnl.formatSigned(),
                          style: TextStyle(color: color, fontWeight: FontWeight.w700, fontFeatures: kTabular)),
                    ]),
                    const SizedBox(height: 3),
                    Row(children: [
                      Text('${formatQty(h.quantity)} sh · avg ${h.averagePrice.toPlainString()}', style: muted),
                      const Spacer(),
                      Text(formatPercent(h.pnlPercent(q.ltp)),
                          style: TextStyle(color: color, fontSize: 12, fontFeatures: kTabular)),
                    ]),
                    const SizedBox(height: 3),
                    Row(children: [
                      Text('LTP ${q.ltp.toPlainString()}', style: muted),
                      const Spacer(),
                      Text('Value ${h.currentValue(q.ltp).format()}', style: muted),
                    ]),
                  ]),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
