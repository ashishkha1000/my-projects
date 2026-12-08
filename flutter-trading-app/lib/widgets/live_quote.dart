import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../app/app_scope.dart';
import '../app/theme.dart';
import '../core/money.dart';
import '../core/stocks.dart';
import '../market/quote.dart';
import 'throttled_semantics.dart';

/// Subscribes to exactly one symbol's quote and rebuilds only when it ticks.
///
/// [flash] jumps to 1 on every tick and decays to 0; [Quote.direction] says
/// whether to flash green or red. Changing [symbol] (e.g. a recycled list row) re-binds
/// to the new symbol, so a row can never show another stock's ticks.
class LiveQuoteBuilder extends StatefulWidget {
  const LiveQuoteBuilder({super.key, required this.symbol, required this.builder, this.flashDuration});

  final String symbol;
  final Widget Function(BuildContext context, Quote quote, Animation<double> flash) builder;

  /// Pass null to disable the flash animation.
  final Duration? flashDuration;

  @override
  State<LiveQuoteBuilder> createState() => _LiveQuoteBuilderState();
}

class _LiveQuoteBuilderState extends State<LiveQuoteBuilder> with SingleTickerProviderStateMixin {
  late final AnimationController _flash = AnimationController(
    vsync: this,
    duration: widget.flashDuration ?? Duration.zero,
    value: 0,
  );
  late ValueListenable<Quote> _source;
  late Quote _quote;
  bool _bound = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_bound) {
      _bind();
      _bound = true;
    }
  }

  @override
  void didUpdateWidget(covariant LiveQuoteBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.symbol != widget.symbol) {
      _source.removeListener(_onTick);
      _flash.value = 0;
      _bind();
    }
  }

  void _bind() {
    _source = AppScope.of(context).feed.watch(widget.symbol);
    _quote = _source.value;
    _source.addListener(_onTick);
  }

  void _onTick() {
    final next = _source.value;
    if (next.symbol != widget.symbol) return; // defensive: never show a foreign tick
    setState(() => _quote = next);
    if (widget.flashDuration != null && next.direction != 0) _flash.reverse(from: 1);
  }

  @override
  void dispose() {
    _source.removeListener(_onTick);
    _flash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _quote, _flash);
}

/// Screen-reader text for a quote: "1,452.30 rupees, up 0.85 percent".
String describeQuote(Quote q) {
  final dir = q.change.isPositive ? 'up' : (q.change.isNegative ? 'down' : 'unchanged');
  return '${q.ltp.toPlainString()} rupees, $dir ${q.changePercent.abs().toStringAsFixed(2)} percent';
}

/// [ThrottledSemantics] bound to one symbol's quote.
class LiveQuoteSemantics extends StatelessWidget {
  const LiveQuoteSemantics({super.key, required this.symbol, required this.child, this.describe});

  final String symbol;
  final Widget child;
  final String Function(Quote quote)? describe;

  @override
  Widget build(BuildContext context) {
    final feed = AppScope.of(context).feed;
    return ThrottledSemantics(
      key: ValueKey(symbol),
      listenable: feed.watch(symbol),
      label: () => (describe ?? describeQuote)(feed.quote(symbol)),
      child: child,
    );
  }
}

/// Background colour for a flashing cell: strong right after the tick, fading out.
Color flashColor(Quote quote, double strength) {
  if (strength <= 0 || quote.direction == 0) return Colors.transparent;
  final base = quote.direction > 0 ? MarketColors.up : MarketColors.down;
  return base.withOpacity(0.28 * strength);
}

/// "+12.40  +0.85%" in the quote's direction colour.
class ChangeText extends StatelessWidget {
  const ChangeText({super.key, required this.change, required this.percent, this.fontSize = 12.5, this.align});

  final Money change;
  final double percent;
  final double fontSize;
  final CrossAxisAlignment? align;

  @override
  Widget build(BuildContext context) {
    final color = MarketColors.forSign(change.sign);
    final style = TextStyle(color: color, fontSize: fontSize, fontFeatures: kTabular, fontWeight: FontWeight.w500);
    final sign = change.isPositive ? '+' : '';
    return Text('$sign${change.toPlainString()}  ${formatPercent(percent)}', style: style);
  }
}

/// Dense one-line row: symbol + name on the left; LTP and change on the right,
/// with a brief green/red flash behind the price on every tick.
class QuoteRow extends StatelessWidget {
  const QuoteRow({super.key, required this.symbol, this.onTap, this.leading, this.trailing, this.showRange = false});

  final String symbol;
  final VoidCallback? onTap;
  final Widget? leading;
  final Widget? trailing;
  final bool showRange;

  @override
  Widget build(BuildContext context) {
    final stock = kStocksBySymbol[symbol]!;
    // The static part (name, symbol) is built once; only the price block is
    // inside the per-symbol listener.
    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 10)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(symbol, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, letterSpacing: 0.2)),
                    const SizedBox(height: 2),
                    Text(stock.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: MarketColors.muted, fontSize: 12)),
                  ],
                ),
              ),
              LiveQuoteSemantics(
                symbol: symbol,
                child: LiveQuoteBuilder(
                  symbol: symbol,
                  flashDuration: const Duration(milliseconds: 450),
                  builder: (context, q, flash) => AnimatedBuilder(
                    animation: flash,
                    builder: (context, _) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: flashColor(q, flash.value),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(q.ltp.toPlainString(),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15.5,
                                fontFeatures: kTabular,
                                color: q.direction == 0 ? Colors.white : MarketColors.forSign(q.direction),
                              )),
                          const SizedBox(height: 2),
                          ChangeText(change: q.change, percent: q.changePercent),
                          if (showRange)
                            Text('L ${q.low.toPlainString()}  H ${q.high.toPlainString()}',
                                style:
                                    const TextStyle(fontSize: 10.5, color: MarketColors.muted, fontFeatures: kTabular)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}
