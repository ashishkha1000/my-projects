import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../market/market_feed.dart';
import '../../widgets/common.dart';

class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Feed settings',
        icon: const Icon(Icons.tune),
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
      );
}

/// Debug settings: tick rate (incl. stress levels), pause/resume, account reset.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final feed = scope.feed;
    final symbols = feed.symbols.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Feed settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const FeedStatsCard(),
          const SizedBox(height: 20),
          const Text('Tick rate (per stock)', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          const SizedBox(height: 4),
          Text('Total ticks/s = rate × $symbols stocks. 5/s and above is the stress range (50+ ticks/s).',
              style: const TextStyle(color: MarketColors.muted)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final rate in MarketFeed.tickRatePresets)
                ChoiceChip(
                  label: Text('${_fmt(rate)}/s  (${_fmt(rate * symbols)} total)'),
                  selected: scope.feedSettings.tickRate == rate,
                  onSelected: (_) => setState(() => scope.feedSettings.setTickRate(rate)),
                ),
            ],
          ),
          const SizedBox(height: 20),
          ValueListenableBuilder(
            valueListenable: feed.stats,
            builder: (context, s, _) => SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Live feed running'),
              subtitle: const Text('Pause to freeze all prices'),
              value: s.running,
              onChanged: (on) => on ? feed.start() : feed.pause(),
            ),
          ),
          const Divider(height: 32),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.restart_alt, color: MarketColors.down),
            title: const Text('Reset trading account'),
            subtitle: const Text('Clears holdings and orders, restores ₹10,00,000 balance'),
            onTap: () async {
              final ok = await confirm(context,
                  title: 'Reset account?',
                  message: 'All holdings and order history will be deleted.',
                  confirmLabel: 'Reset');
              if (ok && context.mounted) {
                scope.portfolio.reset();
                showSnack(context, 'Account reset');
              }
            },
          ),
        ],
      ),
    );
  }

  static String _fmt(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();
}

/// Feed status: running/paused, configured and measured ticks per second.
class FeedStatsCard extends StatelessWidget {
  const FeedStatsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final feed = AppScope.of(context).feed;
    return ValueListenableBuilder(
      valueListenable: feed.stats,
      builder: (context, s, _) {
        final target = s.ticksPerSecondPerStock * feed.symbols.length;
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.circle, size: 10, color: s.running ? MarketColors.up : MarketColors.muted),
                const SizedBox(width: 8),
                Text(s.running ? 'LIVE' : 'PAUSED', style: const TextStyle(fontWeight: FontWeight.w700)),
                const Spacer(),
                _stat('target', '${target.toStringAsFixed(target < 10 ? 1 : 0)}/s'),
                const SizedBox(width: 16),
                _stat('measured', '${s.measuredTicksPerSecond}/s'),
                const SizedBox(width: 16),
                _stat('total', '${s.totalTicks}'),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _stat(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700, fontFeatures: kTabular)),
          Text(label, style: const TextStyle(fontSize: 11, color: MarketColors.muted)),
        ],
      );
}
