import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../core/money.dart' show formatQty;
import '../../core/stocks.dart';
import '../../widgets/live_quote.dart';
import '../../widgets/throttled_semantics.dart';
import 'models.dart';
import 'order_confirmation_screen.dart';
import 'order_validation.dart';
import 'portfolio.dart';

Future<void> openOrderTicket(BuildContext context, {required String symbol, OrderSide side = OrderSide.buy}) {
  return Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => OrderTicketScreen(symbol: symbol, initialSide: side),
  ));
}

/// Market order ticket. The LTP, order value and checks are all live; the
/// order fills at the LTP at the instant Submit is pressed.
class OrderTicketScreen extends StatefulWidget {
  const OrderTicketScreen({super.key, required this.symbol, this.initialSide = OrderSide.buy});

  final String symbol;
  final OrderSide initialSide;

  @override
  State<OrderTicketScreen> createState() => _OrderTicketScreenState();
}

class _OrderTicketScreenState extends State<OrderTicketScreen> {
  late String _symbol = widget.symbol;
  late OrderSide _side = widget.initialSide;
  final _qty = TextEditingController();
  bool _touched = false;
  String? _submitError;

  @override
  void dispose() {
    _qty.dispose();
    super.dispose();
  }

  void _submit(Portfolio portfolio) {
    setState(() => _touched = true);
    final parsed = parseQuantity(_qty.text);
    if (!parsed.isValid) return;
    try {
      final order = portfolio.placeMarketOrder(symbol: _symbol, side: _side, quantity: parsed.quantity!);
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => OrderConfirmationScreen(order: order)));
    } on OrderRejected catch (e) {
      setState(() => _submitError = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final portfolio = scope.portfolio;
    final sideColor = _side == OrderSide.buy ? MarketColors.up : MarketColors.down;
    return Scaffold(
      appBar: AppBar(title: Text('${_side.label} $_symbol')),
      body: ListenableBuilder(
        listenable: portfolio,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              value: _symbol,
              decoration: const InputDecoration(labelText: 'Stock'),
              items: [
                for (final s in kStocks) DropdownMenuItem(value: s.symbol, child: Text('${s.symbol} · ${s.name}')),
              ],
              onChanged: (v) => setState(() {
                _symbol = v!;
                _submitError = null;
              }),
            ),
            const SizedBox(height: 16),
            SegmentedButton<OrderSide>(
              segments: const [
                ButtonSegment(value: OrderSide.buy, label: Text('BUY'), icon: Icon(Icons.call_made)),
                ButtonSegment(value: OrderSide.sell, label: Text('SELL'), icon: Icon(Icons.call_received)),
              ],
              selected: {_side},
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.resolveWith(
                    (s) => s.contains(WidgetState.selected) ? sideColor.withOpacity(0.25) : null),
              ),
              onSelectionChanged: (s) => setState(() {
                _side = s.first;
                _submitError = null;
              }),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: LiveQuoteSemantics(
                  symbol: _symbol,
                  describe: (q) => 'Last traded price ${describeQuote(q)}',
                  child: LiveQuoteBuilder(
                    key: ValueKey(_symbol),
                    symbol: _symbol,
                    flashDuration: const Duration(milliseconds: 450),
                    builder: (context, q, flash) => AnimatedBuilder(
                      animation: flash,
                      builder: (context, _) => Container(
                        color: flashColor(q, flash.value),
                        child: Row(
                          children: [
                            const Text('LTP', style: TextStyle(color: MarketColors.muted)),
                            const Spacer(),
                            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                              Text(q.ltp.format(),
                                  key: const Key('ticket-ltp'),
                                  style: const TextStyle(
                                      fontSize: 22, fontWeight: FontWeight.w700, fontFeatures: kTabular)),
                              ChangeText(change: q.change, percent: q.changePercent),
                            ]),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('qty-field'),
              controller: _qty,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
              // Allow '.' and '-' through so invalid input gets an explanation, not silence.
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]'))],
              decoration: InputDecoration(
                labelText: 'Quantity (shares)',
                errorText: _touched || _qty.text.isNotEmpty ? parseQuantity(_qty.text).error : null,
                errorMaxLines: 2,
              ),
              onChanged: (_) => setState(() => _submitError = null),
              onSubmitted: (_) => _submit(portfolio),
            ),
            const SizedBox(height: 16),
            _summary(portfolio),
          ],
        ),
      ),
    );
  }

  /// Order value, funds/holdings check and submit — rebuilt on every tick of this symbol.
  Widget _summary(Portfolio portfolio) {
    return ValueListenableBuilder(
      valueListenable: AppScope.of(context).feed.watch(_symbol),
      builder: (context, q, _) {
        final parsed = parseQuantity(_qty.text);
        final qty = parsed.quantity;
        final value = qty == null ? null : q.ltp.times(qty);
        final held = portfolio.heldQuantity(_symbol);
        final fundsError = qty == null
            ? null
            : checkFunds(side: _side, quantity: qty, price: q.ltp, balance: portfolio.balance, heldQuantity: held);
        final error = _submitError ?? fundsError;
        final canSubmit = parsed.isValid && fundsError == null;
        final color = _side == OrderSide.buy ? MarketColors.up : MarketColors.down;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ThrottledSemantics(
              key: ValueKey('value-$_symbol-${_qty.text}'),
              listenable: AppScope.of(context).feed.watch(_symbol),
              label: () {
                final v = qty == null ? null : AppScope.of(context).feed.quote(_symbol).ltp.times(qty);
                return 'Estimated order value ${v?.format() ?? 'not available'}';
              },
              child: _line('Est. order value', value?.format() ?? '—', bold: true),
            ),
            if (_side == OrderSide.buy)
              _line('Available balance', portfolio.balance.format())
            else
              _line('Shares held', formatQty(held)),
            if (_side == OrderSide.buy && value != null && value <= portfolio.balance) _line('Balance after', (portfolio.balance - value).format()),
            if (error != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(error, key: const Key('ticket-error'), style: const TextStyle(color: MarketColors.down)),
              ),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('submit-order'),
              style: FilledButton.styleFrom(backgroundColor: color, minimumSize: const Size.fromHeight(52)),
              onPressed: canSubmit ? () => _submit(portfolio) : null,
              child: Text('${_side.label.toUpperCase()} ${qty == null ? '' : formatQty(qty)} $_symbol at market'),
            ),
            const SizedBox(height: 8),
            const Text('Market order · fills at the live price when you tap submit',
                textAlign: TextAlign.center, style: TextStyle(color: MarketColors.muted, fontSize: 12)),
          ],
        );
      },
    );
  }

  Widget _line(String label, String value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Text(label, style: const TextStyle(color: MarketColors.muted)),
          const Spacer(),
          Text(value,
              style: TextStyle(
                  fontFeatures: kTabular,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
                  fontSize: bold ? 17 : 14)),
        ]),
      );
}
