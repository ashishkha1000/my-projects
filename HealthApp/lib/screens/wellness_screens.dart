import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/catalog.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../services/step_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

const _dayLetters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

class WellnessTab extends StatelessWidget {
  const WellnessTab({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final steps = store.todaySteps;
        final last = store.lastSleep;
        final enrolled = programs.where((p) => store.isEnrolled(p.id)).toList();
        final u = store.user!;
        final bmi = u.weightKg / ((u.heightCm / 100) * (u.heightCm / 100));
        return Scaffold(
          appBar: AppBar(title: const Text('Wellness')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Row(children: [
                Expanded(
                  child: _TrackerCard(
                    icon: Icons.directions_walk_rounded,
                    color: AppColors.steps,
                    title: 'Steps',
                    value: fmtNum.format(steps),
                    sub: '${((steps / store.stepGoal) * 100).clamp(0, 999).round()}% of goal',
                    progress: steps / store.stepGoal,
                    onTap: () => push(context, const StepsScreen()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TrackerCard(
                    icon: Icons.bedtime_outlined,
                    color: AppColors.sleep,
                    title: 'Sleep',
                    value: store.sleepStartedAt != null ? 'Sleeping' : (last == null ? '--' : fmtHours(last.hours)),
                    sub: last == null ? 'Tap to log' : 'Last night',
                    progress: last == null ? 0 : last.hours / 8,
                    onTap: () => push(context, const SleepScreen()),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: _TrackerCard(
                    icon: Icons.water_drop_outlined,
                    color: AppColors.water,
                    title: 'Water',
                    value: '${store.todayWater} / ${store.waterGoal}',
                    sub: 'glasses today',
                    progress: store.todayWater / store.waterGoal,
                    onTap: () => push(context, const WaterScreen()),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _TrackerCard(
                    icon: Icons.monitor_weight_outlined,
                    color: AppColors.accent,
                    title: 'BMI',
                    value: bmi.toStringAsFixed(1),
                    sub: bmiCategory(bmi).$1,
                    progress: (bmi / 40),
                    onTap: () => push(context, const BmiScreen()),
                  ),
                ),
              ]),
              SectionTitle('My programs',
                  action: 'Explore', onAction: () => push(context, const ProgramsScreen())),
              if (enrolled.isEmpty)
                Card(
                  child: ListTile(
                    leading: const IconBadge(Icons.emoji_events_outlined, AppColors.accent),
                    title: const Text('Join a preventive program'),
                    subtitle: const Text('Guided programs for diabetes, heart health, weight, stress & sleep.'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => push(context, const ProgramsScreen()),
                  ),
                )
              else
                ...enrolled.map((p) => Padding(padding: const EdgeInsets.only(bottom: 10), child: ProgramCard(p))),
              const SectionTitle('Health tools'),
              Card(
                child: Column(children: [
                  ListTile(
                    leading: const IconBadge(Icons.calculate_outlined, AppColors.accent),
                    title: const Text('BMI calculator'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => push(context, const BmiScreen()),
                  ),
                  const Divider(height: 1, indent: 72),
                  ListTile(
                    leading: const IconBadge(Icons.air, AppColors.primary),
                    title: const Text('Breathing exercise'),
                    subtitle: const Text('Box breathing to relax in 2 minutes'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => push(context, const BreathingScreen()),
                  ),
                ]),
              ),
            ],
          ),
        );
      },
    );
  }
}

(String, Color) bmiCategory(double bmi) {
  if (bmi < 18.5) return ('Underweight', AppColors.water);
  if (bmi < 25) return ('Healthy', AppColors.success);
  if (bmi < 30) return ('Overweight', AppColors.warning);
  return ('Obese', AppColors.danger);
}

class _TrackerCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title, value, sub;
  final double progress;
  final VoidCallback onTap;
  const _TrackerCard(
      {required this.icon,
      required this.color,
      required this.title,
      required this.value,
      required this.sub,
      required this.progress,
      required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(icon, color: color),
                const SizedBox(width: 6),
                Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
              ]),
              const SizedBox(height: 10),
              Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              Text(sub, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress.clamp(0, 1).toDouble(),
                  minHeight: 6,
                  color: color,
                  backgroundColor: color.withOpacity(0.15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================ Steps

class StepsScreen extends StatefulWidget {
  const StepsScreen({super.key});
  @override
  State<StepsScreen> createState() => _StepsScreenState();
}

class _StepsScreenState extends State<StepsScreen> {
  @override
  void initState() {
    super.initState();
    if (!StepService.permitted) {
      StepService.init().then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  Future<void> _editGoal() async {
    final ctrl = TextEditingController(text: '${store.stepGoal}');
    final v = await showDialog<int>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Daily step goal'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(suffixText: 'steps'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          TextButton(
              onPressed: () {
                final n = int.tryParse(ctrl.text) ?? 0;
                Navigator.pop(c, n);
              },
              child: const Text('Save')),
        ],
      ),
    );
    if (v == null) return;
    if (v < 1000 || v > 50000) {
      if (mounted) showSnack(context, 'Choose a goal between 1,000 and 50,000', error: true);
      return;
    }
    store.setStepGoal(v);
  }

  Future<void> _addManual() async {
    final ctrl = TextEditingController();
    final v = await showDialog<int>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Add steps manually'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: const InputDecoration(hintText: 'e.g. 1500', suffixText: 'steps'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, int.tryParse(ctrl.text)), child: const Text('Add')),
        ],
      ),
    );
    if (v != null && v > 0 && v <= 50000) store.addManualSteps(v);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final steps = store.todaySteps;
        final week = store.lastDaysSteps(7);
        final avg = week.fold<int>(0, (s, e) => s + e.value) / 7;
        final best = week.fold<int>(0, (s, e) => e.value > s ? e.value : s);
        return Scaffold(
          appBar: AppBar(title: const Text('Step tracker'), actions: [
            IconButton(onPressed: _editGoal, icon: const Icon(Icons.flag_outlined), tooltip: 'Set goal'),
          ]),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _addManual,
            icon: const Icon(Icons.add),
            label: const Text('Add steps'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
            children: [
              if (!StepService.available || !StepService.permitted)
                Card(
                  color: const Color(0xFFFFF4E5),
                  child: ListTile(
                    leading: const Icon(Icons.info_outline, color: AppColors.warning),
                    title: Text(!StepService.available ? 'Step sensor not available' : 'Permission needed'),
                    subtitle: Text(!StepService.available
                        ? 'This device has no step counter sensor. You can add steps manually.'
                        : 'Allow Physical Activity access so HealthApp can count your steps.'),
                    trailing: StepService.available
                        ? TextButton(
                            onPressed: () async {
                              await StepService.init();
                              if (mounted) setState(() {});
                            },
                            child: const Text('Allow'))
                        : null,
                  ),
                ),
              const SizedBox(height: 12),
              Center(
                child: ProgressRing(
                  progress: steps / store.stepGoal,
                  size: 220,
                  stroke: 16,
                  color: AppColors.steps,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.directions_walk_rounded, color: AppColors.steps, size: 32),
                    Text(fmtNum.format(steps), style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w800)),
                    Text('of ${fmtNum.format(store.stepGoal)} steps', style: const TextStyle(color: AppColors.muted)),
                  ]),
                ),
              ),
              const SizedBox(height: 20),
              Row(children: [
                _metric(Icons.route_outlined, '${StepService.distanceKm(steps).toStringAsFixed(2)} km', 'Distance'),
                _metric(Icons.local_fire_department_outlined, '${StepService.calories(steps).round()}', 'kcal'),
                _metric(Icons.timer_outlined, '${(steps / 100).round()} min', 'Active'),
              ]),
              const SectionTitle('Last 7 days'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    MiniBarChart(
                      values: week.map((e) => e.value.toDouble()).toList(),
                      labels: week.map((e) => _dayLetters[e.key.weekday - 1]).toList(),
                      color: AppColors.steps,
                      goal: store.stepGoal.toDouble(),
                      valueLabel: (v) => v >= 1000 ? '${(v / 1000).toStringAsFixed(1)}k' : v.round().toString(),
                    ),
                    const Divider(height: 24),
                    Row(children: [
                      Expanded(child: InfoRow('Daily average', fmtNum.format(avg.round()))),
                    ]),
                    InfoRow('Best day', fmtNum.format(best)),
                    InfoRow('Goal reached', '${week.where((e) => e.value >= store.stepGoal).length} of 7 days'),
                  ]),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _metric(IconData i, String v, String l) => Expanded(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Column(children: [
              Icon(i, color: AppColors.steps),
              const SizedBox(height: 4),
              Text(v, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(l, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ]),
          ),
        ),
      );
}

// ============================================================ Sleep

class SleepScreen extends StatefulWidget {
  const SleepScreen({super.key});
  @override
  State<SleepScreen> createState() => _SleepScreenState();
}

class _SleepScreenState extends State<SleepScreen> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted && store.sleepStartedAt != null) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<int?> _askQuality() => showModalBottomSheet<int>(
        context: context,
        builder: (c) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('How did you sleep?', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: List.generate(5, (i) {
                  const icons = [
                    Icons.sentiment_very_dissatisfied,
                    Icons.sentiment_dissatisfied,
                    Icons.sentiment_neutral,
                    Icons.sentiment_satisfied,
                    Icons.sentiment_very_satisfied
                  ];
                  return IconButton(
                    iconSize: 40,
                    color: AppColors.sleep,
                    onPressed: () => Navigator.pop(c, i + 1),
                    icon: Icon(icons[i]),
                  );
                }),
              ),
            ]),
          ),
        ),
      );

  Future<void> _toggleSleep() async {
    if (store.sleepStartedAt == null) {
      await store.startSleep();
      if (mounted) showSnack(context, 'Sleep mode on. Tap "I\'m awake" when you wake up.');
    } else {
      final elapsed = DateTime.now().difference(store.sleepStartedAt!);
      if (elapsed.inMinutes < 10) {
        final discard = await confirmDialog(context, 'Too short',
            'Less than 10 minutes recorded. Discard this sleep session?', confirm: 'Discard');
        if (discard) await store.cancelSleep();
        return;
      }
      final q = await _askQuality();
      final log = await store.stopSleep(q ?? 3);
      if (log != null && mounted) showSnack(context, 'Logged ${fmtHours(log.hours)} of sleep');
    }
  }

  Future<void> _manualLog() async {
    final now = DateTime.now();
    final bed = await showTimePicker(
        context: context, initialTime: const TimeOfDay(hour: 23, minute: 0), helpText: 'Bedtime');
    if (bed == null || !mounted) return;
    final wake = await showTimePicker(
        context: context, initialTime: const TimeOfDay(hour: 7, minute: 0), helpText: 'Wake-up time');
    if (wake == null || !mounted) return;
    var end = DateTime(now.year, now.month, now.day, wake.hour, wake.minute);
    if (end.isAfter(now)) end = end.subtract(const Duration(days: 1));
    var start = DateTime(end.year, end.month, end.day, bed.hour, bed.minute);
    if (!start.isBefore(end)) start = start.subtract(const Duration(days: 1));
    final hours = end.difference(start).inMinutes / 60;
    if (hours > 16) {
      showSnack(context, 'That is more than 16 hours — please check the times', error: true);
      return;
    }
    final q = await _askQuality();
    await store.addSleep(SleepLog(start: start, end: end, quality: q ?? 3));
    if (mounted) showSnack(context, 'Logged ${fmtHours(hours)} of sleep');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final sleeping = store.sleepStartedAt != null;
        final week = store.lastDaysSleep(7);
        final logged = week.where((e) => e.value > 0).toList();
        final avg = logged.isEmpty ? 0.0 : logged.fold<double>(0, (s, e) => s + e.value) / logged.length;
        return Scaffold(
          appBar: AppBar(title: const Text('Sleep tracker')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF3B2F8F), AppColors.sleep]),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(children: [
                  Icon(sleeping ? Icons.nightlight_round : Icons.wb_sunny_outlined, color: Colors.white, size: 44),
                  const SizedBox(height: 10),
                  Text(
                    sleeping
                        ? 'Sleeping for ${fmtHours(DateTime.now().difference(store.sleepStartedAt!).inMinutes / 60)}'
                        : 'Ready for bed?',
                    style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    sleeping
                        ? 'Started at ${fmtTime.format(store.sleepStartedAt!)}'
                        : 'Start sleep mode when you go to bed.',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.sleep),
                    onPressed: _toggleSleep,
                    icon: Icon(sleeping ? Icons.alarm_on : Icons.bedtime),
                    label: Text(sleeping ? 'I\'m awake' : 'Start sleep'),
                  ),
                ]),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _manualLog,
                icon: const Icon(Icons.edit_note),
                label: const Text('Log past sleep manually'),
              ),
              const SectionTitle('Last 7 days'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    MiniBarChart(
                      values: week.map((e) => e.value).toList(),
                      labels: week.map((e) => _dayLetters[e.key.weekday - 1]).toList(),
                      color: AppColors.sleep,
                      goal: 8,
                      valueLabel: (v) => v.toStringAsFixed(1),
                    ),
                    const Divider(height: 24),
                    InfoRow('Average sleep', logged.isEmpty ? '--' : fmtHours(avg)),
                    InfoRow('Recommended', '7–9 hours'),
                  ]),
                ),
              ),
              const SectionTitle('History'),
              if (store.sleepLogs.isEmpty)
                const Card(child: ListTile(title: Text('No sleep logged yet')))
              else
                ...store.sleepLogs.take(14).map((l) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          leading: const IconBadge(Icons.bedtime_outlined, AppColors.sleep),
                          title: Text(fmtHours(l.hours), style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text('${fmtDay.format(l.start)} ${fmtTime.format(l.start)} → ${fmtTime.format(l.end)}'),
                          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                            Text('★' * l.quality, style: const TextStyle(color: AppColors.warning)),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 20),
                              onPressed: () => store.removeSleep(l),
                            ),
                          ]),
                        ),
                      ),
                    )),
            ],
          ),
        );
      },
    );
  }
}

// ============================================================ Water

class WaterScreen extends StatelessWidget {
  const WaterScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final w = store.todayWater;
        return Scaffold(
          appBar: AppBar(title: const Text('Water intake')),
          body: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              const SizedBox(height: 20),
              ProgressRing(
                progress: w / store.waterGoal,
                size: 220,
                stroke: 16,
                color: AppColors.water,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.water_drop, color: AppColors.water, size: 36),
                  Text('$w', style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w800)),
                  Text('of ${store.waterGoal} glasses', style: const TextStyle(color: AppColors.muted)),
                ]),
              ),
              const SizedBox(height: 12),
              Text('${w * 250} ml today', style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 28),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                IconButton.outlined(
                    iconSize: 32, onPressed: w > 0 ? () => store.changeWater(-1) : null, icon: const Icon(Icons.remove)),
                const SizedBox(width: 28),
                IconButton.filled(
                    iconSize: 40,
                    style: IconButton.styleFrom(backgroundColor: AppColors.water),
                    onPressed: () {
                      store.changeWater(1);
                      if (store.todayWater == store.waterGoal) showSnack(context, 'Goal reached — great job staying hydrated!');
                    },
                    icon: const Icon(Icons.add)),
              ]),
              const SizedBox(height: 28),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: List.generate(
                  store.waterGoal,
                  (i) => Icon(i < w ? Icons.local_drink : Icons.local_drink_outlined,
                      color: i < w ? AppColors.water : AppColors.muted.withOpacity(0.4), size: 30),
                ),
              ),
              const Spacer(),
              const Text('1 glass = 250 ml. Adults need about 2–3 litres of fluids daily.',
                  textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
            ]),
          ),
        );
      },
    );
  }
}

// ============================================================ BMI

class BmiScreen extends StatefulWidget {
  const BmiScreen({super.key});
  @override
  State<BmiScreen> createState() => _BmiScreenState();
}

class _BmiScreenState extends State<BmiScreen> {
  late double _h = store.user!.heightCm;
  late double _w = store.user!.weightKg;

  @override
  Widget build(BuildContext context) {
    final bmi = _w / ((_h / 100) * (_h / 100));
    final cat = bmiCategory(bmi);
    final lo = 18.5 * (_h / 100) * (_h / 100);
    final hi = 24.9 * (_h / 100) * (_h / 100);
    return Scaffold(
      appBar: AppBar(title: const Text('BMI calculator')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                Text(bmi.toStringAsFixed(1), style: TextStyle(fontSize: 56, fontWeight: FontWeight.w800, color: cat.$2)),
                StatusChip(cat.$1),
                const SizedBox(height: 10),
                Text('Healthy weight for your height: ${lo.toStringAsFixed(0)}–${hi.toStringAsFixed(0)} kg',
                    style: const TextStyle(color: AppColors.muted)),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Height: ${_h.round()} cm', style: const TextStyle(fontWeight: FontWeight.w700)),
                Slider(value: _h, min: 120, max: 220, divisions: 100, onChanged: (v) => setState(() => _h = v)),
                Text('Weight: ${_w.toStringAsFixed(1)} kg', style: const TextStyle(fontWeight: FontWeight.w700)),
                Slider(value: _w, min: 30, max: 180, divisions: 300, onChanged: (v) => setState(() => _w = v)),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              final u = store.user!;
              u.heightCm = _h.roundToDouble();
              u.weightKg = double.parse(_w.toStringAsFixed(1));
              await store.setUser(u);
              if (context.mounted) showSnack(context, 'Saved to your profile');
            },
            child: const Text('Save to profile'),
          ),
          const SizedBox(height: 16),
          const Text('BMI is a screening tool and does not diagnose body fat or health. Consult a doctor for advice.',
              textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted, fontSize: 12)),
        ],
      ),
    );
  }
}

// ============================================================ Breathing

class BreathingScreen extends StatefulWidget {
  const BreathingScreen({super.key});
  @override
  State<BreathingScreen> createState() => _BreathingScreenState();
}

class _BreathingScreenState extends State<BreathingScreen> with SingleTickerProviderStateMixin {
  Timer? _timer;
  int _phase = 0; // 0 inhale, 1 hold, 2 exhale, 3 hold
  int _sec = 4;
  int _cycles = 0;
  bool _running = false;
  static const _labels = ['Breathe in', 'Hold', 'Breathe out', 'Hold'];

  void _toggle() {
    if (_running) {
      _timer?.cancel();
      setState(() => _running = false);
      return;
    }
    setState(() {
      _running = true;
      _phase = 0;
      _sec = 4;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {
        _sec--;
        if (_sec == 0) {
          _phase = (_phase + 1) % 4;
          _sec = 4;
          if (_phase == 0) _cycles++;
          HapticFeedback.lightImpact();
        }
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final big = _running && (_phase == 0 || _phase == 1);
    return Scaffold(
      appBar: AppBar(title: const Text('Box breathing')),
      body: Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          AnimatedContainer(
            duration: const Duration(seconds: 4),
            curve: Curves.easeInOut,
            width: big ? 240 : 140,
            height: big ? 240 : 140,
            decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.18), shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(_running ? '$_sec' : '',
                style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: AppColors.primary)),
          ),
          const SizedBox(height: 30),
          Text(_running ? _labels[_phase] : 'Inhale 4s • Hold 4s • Exhale 4s • Hold 4s',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text('Cycles completed: $_cycles', style: const TextStyle(color: AppColors.muted)),
          const SizedBox(height: 30),
          SizedBox(
            width: 200,
            child: FilledButton(onPressed: _toggle, child: Text(_running ? 'Stop' : 'Start')),
          ),
        ]),
      ),
    );
  }
}

// ============================================================ Programs

class ProgramsScreen extends StatelessWidget {
  const ProgramsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Preventive programs')),
        body: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: programs.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) => ProgramCard(programs[i]),
        ),
      ),
    );
  }
}

class ProgramCard extends StatelessWidget {
  final WellnessProgram p;
  const ProgramCard(this.p, {super.key});
  @override
  Widget build(BuildContext context) {
    final enrolled = store.isEnrolled(p.id);
    final done = store.tasksDone(p.id).length;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => push(context, ProgramDetailScreen(program: p)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(children: [
            IconBadge(p.icon, p.color, size: 52),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(p.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                Text(enrolled ? 'Today: $done of ${p.dailyTasks.length} tasks done' : '${p.weeks} weeks • ${p.subtitle}',
                    style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                if (enrolled) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: done / p.dailyTasks.length,
                    color: p.color,
                    backgroundColor: p.color.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ]),
            ),
            const SizedBox(width: 8),
            enrolled ? const StatusChip('Enrolled') : const Icon(Icons.chevron_right),
          ]),
        ),
      ),
    );
  }
}

class ProgramDetailScreen extends StatelessWidget {
  final WellnessProgram program;
  const ProgramDetailScreen({super.key, required this.program});
  @override
  Widget build(BuildContext context) {
    final p = program;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final enrolled = store.isEnrolled(p.id);
        final done = store.tasksDone(p.id);
        final start = enrolled ? DateTime.parse(store.enrolledPrograms[p.id]!) : null;
        final week = start == null ? 0 : (DateTime.now().difference(start).inDays ~/ 7 + 1).clamp(1, p.weeks);
        return Scaffold(
          appBar: AppBar(title: Text(p.title)),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: p.color.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(p.icon, size: 44, color: p.color),
                  const SizedBox(height: 10),
                  Text(p.subtitle, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  Text(p.description, style: const TextStyle(height: 1.4)),
                  const SizedBox(height: 12),
                  Text(enrolled ? 'Week $week of ${p.weeks} • ${store.programDaysActive(p.id)} active days' : '${p.weeks}-week program • Free',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ]),
              ),
              SectionTitle(enrolled ? 'Today\'s tasks' : 'Daily habits you will build'),
              Card(
                child: Column(
                  children: List.generate(p.dailyTasks.length, (i) {
                    if (!enrolled) {
                      return ListTile(
                        leading: Icon(Icons.check_circle_outline, color: p.color),
                        title: Text(p.dailyTasks[i]),
                      );
                    }
                    return CheckboxListTile(
                      value: done.contains(i),
                      activeColor: p.color,
                      title: Text(p.dailyTasks[i],
                          style: TextStyle(decoration: done.contains(i) ? TextDecoration.lineThrough : null)),
                      onChanged: (_) {
                        store.toggleTask(p.id, i);
                        if (!done.contains(i) && done.length + 1 == p.dailyTasks.length) {
                          showSnack(context, 'All tasks done for today. Keep it up!');
                        }
                      },
                    );
                  }),
                ),
              ),
              const SizedBox(height: 20),
              if (!enrolled)
                FilledButton(
                  onPressed: () {
                    store.enroll(p.id);
                    showSnack(context, 'Enrolled in ${p.title}');
                  },
                  child: const Text('Join program'),
                )
              else
                TextButton(
                  onPressed: () async {
                    if (await confirmDialog(context, 'Leave program?', 'Your progress in this program will be cleared.',
                        confirm: 'Leave', danger: true)) {
                      store.leaveProgram(p.id);
                    }
                  },
                  child: const Text('Leave program', style: TextStyle(color: AppColors.danger)),
                ),
            ],
          ),
        );
      },
    );
  }
}
