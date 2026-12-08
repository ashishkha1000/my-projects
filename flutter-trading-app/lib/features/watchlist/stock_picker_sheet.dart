import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../core/stocks.dart';
import '../../widgets/live_quote.dart';
import 'watchlist.dart';
import 'watchlist_controller.dart';

/// Bottom sheet listing all 10 stocks with live prices; ticked = in the list.
Future<void> showStockPicker(BuildContext context, WatchlistController controller, Watchlist watchlist) async {
  final selected = await showModalBottomSheet<Set<String>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _StockPicker(watchlist: watchlist),
  );
  if (selected == null) return;
  controller.setSymbols(watchlist.id, selected);
}

class _StockPicker extends StatefulWidget {
  const _StockPicker({required this.watchlist});
  final Watchlist watchlist;

  @override
  State<_StockPicker> createState() => _StockPickerState();
}

class _StockPickerState extends State<_StockPicker> {
  late final Set<String> _selected = widget.watchlist.symbols.toSet();

  @override
  Widget build(BuildContext context) {
    final feed = AppScope.of(context).feed;
    assert(feed.symbols.length == kStocks.length);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      builder: (context, scroll) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text('Add to "${widget.watchlist.name}"',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                ),
                Text('${_selected.length} selected', style: const TextStyle(color: MarketColors.muted)),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              controller: scroll,
              itemCount: kStocks.length,
              itemBuilder: (context, i) {
                final stock = kStocks[i];
                final checked = _selected.contains(stock.symbol);
                return CheckboxListTile(
                  key: ValueKey(stock.symbol),
                  value: checked,
                  onChanged: (v) =>
                      setState(() => v == true ? _selected.add(stock.symbol) : _selected.remove(stock.symbol)),
                  title: Text(stock.symbol, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(stock.name, style: const TextStyle(color: MarketColors.muted)),
                  secondary: SizedBox(
                    width: 110,
                    child: LiveQuoteSemantics(
                      symbol: stock.symbol,
                      child: LiveQuoteBuilder(
                        symbol: stock.symbol,
                        builder: (context, q, _) => Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(q.ltp.toPlainString(),
                                style: const TextStyle(fontWeight: FontWeight.w600, fontFeatures: kTabular)),
                            Text(
                              '${q.changePercent >= 0 ? '+' : ''}${q.changePercent.toStringAsFixed(2)}%',
                              style: TextStyle(
                                  fontSize: 12, fontFeatures: kTabular, color: MarketColors.forSign(q.change.sign)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, _selected),
                  child: const Text('Save'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
