import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 72});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
            colors: [Color(0xFF13B39E), AppColors.primaryDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Icon(Icons.monitor_heart_rounded, color: Colors.white, size: size * 0.6),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;
  const SectionTitle(this.title, {super.key, this.action, this.onAction});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
      child: Row(
        children: [
          Expanded(
              child: Text(title,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.text))),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              child: Text(action!,
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }
}

class IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const IconBadge(this.icon, this.color, {super.key, this.size = 44});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(size * 0.3)),
      child: Icon(icon, color: color, size: size * 0.55),
    );
  }
}

class StatusChip extends StatelessWidget {
  final String label;
  const StatusChip(this.label, {super.key});

  Color get color {
    switch (label.toLowerCase()) {
      case 'upcoming':
      case 'submitted':
      case 'placed':
      case 'open':
        return AppColors.steps;
      case 'under review':
      case 'packed':
      case 'shipped':
        return AppColors.warning;
      case 'approved':
      case 'settled':
      case 'completed':
      case 'delivered':
      case 'resolved':
        return AppColors.success;
      case 'cancelled':
      case 'rejected':
        return AppColors.danger;
    }
    return AppColors.muted;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  const EmptyState(
      {super.key, required this.icon, required this.title, required this.message, this.actionLabel, this.onAction});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconBadge(icon, AppColors.primary, size: 72),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
            if (actionLabel != null) ...[
              const SizedBox(height: 20),
              SizedBox(width: 220, child: FilledButton(onPressed: onAction, child: Text(actionLabel!))),
            ],
          ],
        ),
      ),
    );
  }
}

/// Circular progress ring with a child in the middle.
class ProgressRing extends StatelessWidget {
  final double progress; // 0..1
  final double size;
  final double stroke;
  final Color color;
  final Widget child;
  const ProgressRing(
      {super.key, required this.progress, required this.size, required this.color, required this.child, this.stroke = 10});
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(progress.clamp(0, 1).toDouble(), color, stroke),
        child: Center(child: child),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double p;
  final Color color;
  final double stroke;
  _RingPainter(this.p, this.color, this.stroke);
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final bg = Paint()
      ..color = color.withOpacity(0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    final fg = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, bg);
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * p, false, fg);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.p != p || old.color != color;
}

/// Minimal bar chart (no external dependency).
class MiniBarChart extends StatelessWidget {
  final List<double> values;
  final List<String> labels;
  final Color color;
  final double? goal;
  final double height;
  final String Function(double)? valueLabel;
  const MiniBarChart(
      {super.key,
      required this.values,
      required this.labels,
      required this.color,
      this.goal,
      this.height = 160,
      this.valueLabel});
  @override
  Widget build(BuildContext context) {
    final maxV = [...values, goal ?? 0, 1.0].reduce(math.max);
    return SizedBox(
      height: height,
      child: LayoutBuilder(builder: (context, c) {
        final chartH = c.maxHeight - 40;
        return Stack(
          children: [
            if (goal != null && goal! > 0)
              Positioned(
                left: 0,
                right: 0,
                top: 18 + chartH * (1 - goal! / maxV),
                child: Container(height: 1, color: color.withOpacity(0.4)),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(values.length, (i) {
                final v = values[i];
                final h = math.max(4.0, chartH * (v / maxV));
                final isLast = i == values.length - 1;
                return Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(v == 0 ? '' : (valueLabel?.call(v) ?? v.round().toString()),
                          style: const TextStyle(fontSize: 9, color: AppColors.muted)),
                      const SizedBox(height: 2),
                      Container(
                        height: h,
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: isLast ? color : color.withOpacity(0.45),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(labels[i],
                          style: TextStyle(
                              fontSize: 11,
                              color: isLast ? AppColors.text : AppColors.muted,
                              fontWeight: isLast ? FontWeight.w700 : FontWeight.normal)),
                    ],
                  ),
                );
              }),
            ),
          ],
        );
      }),
    );
  }
}

class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const InfoRow(this.label, this.value, {super.key, this.bold = false});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 2, child: Text(label, style: const TextStyle(color: AppColors.muted))),
          Expanded(
              flex: 3,
              child: Text(value,
                  textAlign: TextAlign.right,
                  style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w500))),
        ],
      ),
    );
  }
}

/// Horizontal list of the next [days] dates.
class DateStrip extends StatelessWidget {
  final DateTime selected;
  final ValueChanged<DateTime> onChanged;
  final int days;
  final int startOffset;
  const DateStrip(
      {super.key, required this.selected, required this.onChanged, this.days = 10, this.startOffset = 0});
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final base = DateTime(now.year, now.month, now.day);
    return SizedBox(
      height: 74,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: days,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, i) {
          final d = base.add(Duration(days: i + startOffset));
          final sel = d.year == selected.year && d.month == selected.month && d.day == selected.day;
          return GestureDetector(
            onTap: () => onChanged(d),
            child: Container(
              width: 58,
              decoration: BoxDecoration(
                color: sel ? AppColors.primary : Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: sel ? AppColors.primary : const Color(0xFFDCE3E6)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][d.weekday - 1],
                      style: TextStyle(fontSize: 12, color: sel ? Colors.white70 : AppColors.muted)),
                  const SizedBox(height: 4),
                  Text('${d.day}',
                      style: TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w700, color: sel ? Colors.white : AppColors.text)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Time slot chooser. Slots in the past (for today) are disabled.
class SlotPicker extends StatelessWidget {
  final DateTime date;
  final String? selected;
  final ValueChanged<String> onChanged;
  final List<String> slots;
  const SlotPicker(
      {super.key, required this.date, required this.selected, required this.onChanged, this.slots = defaultSlots});

  static const defaultSlots = [
    '08:00 AM', '09:00 AM', '10:00 AM', '11:00 AM', '12:00 PM', '02:00 PM',
    '03:00 PM', '04:00 PM', '05:00 PM', '06:00 PM', '07:00 PM', '08:00 PM',
  ];

  static DateTime combine(DateTime date, String slot) {
    final parts = slot.split(RegExp(r'[: ]'));
    var h = int.parse(parts[0]) % 12;
    if (parts[2] == 'PM') h += 12;
    return DateTime(date.year, date.month, date.day, h, int.parse(parts[1]));
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: slots.map((s) {
        final past = combine(date, s).isBefore(DateTime.now().add(const Duration(minutes: 30)));
        final sel = s == selected;
        return ChoiceChip(
          label: Text(s),
          selected: sel,
          onSelected: past ? null : (_) => onChanged(s),
          selectedColor: AppColors.primary,
          labelStyle: TextStyle(color: sel ? Colors.white : (past ? Colors.black26 : AppColors.text)),
          showCheckmark: false,
        );
      }).toList(),
    );
  }
}

void showSnack(BuildContext context, String msg, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg),
      behavior: SnackBarBehavior.floating,
      backgroundColor: error ? AppColors.danger : AppColors.text,
    ));
}

Future<bool> confirmDialog(BuildContext context, String title, String message,
    {String confirm = 'Yes', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('No')),
        TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(confirm, style: TextStyle(color: danger ? AppColors.danger : AppColors.primary))),
      ],
    ),
  );
  return r ?? false;
}

/// Full screen success page used after bookings / orders / claims.
class SuccessScreen extends StatelessWidget {
  final String title;
  final String message;
  final List<Widget> details;
  final String buttonLabel;
  const SuccessScreen(
      {super.key, required this.title, required this.message, this.details = const [], this.buttonLabel = 'Done'});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(color: AppColors.success.withOpacity(0.12), shape: BoxShape.circle),
                child: const Icon(Icons.check_circle_rounded, size: 72, color: AppColors.success),
              ),
              const SizedBox(height: 24),
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 24),
              if (details.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: AppColors.bg, borderRadius: BorderRadius.circular(16)),
                  child: Column(children: details),
                ),
              const Spacer(),
              FilledButton(
                  onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst), child: Text(buttonLabel)),
            ],
          ),
        ),
      ),
    );
  }
}

Future<T?> push<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));
