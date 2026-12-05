import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../services/step_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'insurance_screens.dart';
import 'profile_screens.dart';
import 'service_screens.dart';
import 'wellness_screens.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    StepService.init();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      store.refresh();
      if (!StepService.permitted) StepService.init(askPermission: false);
    }
  }

  void goTo(int i) => setState(() => _tab = i);

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomeTab(onNavigate: goTo),
      const ServicesTab(),
      const WellnessTab(),
      const InsuranceTab(),
      const ProfileTab(),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: goTo,
        backgroundColor: Colors.white,
        indicatorColor: AppColors.primary.withOpacity(0.14),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.medical_services_outlined), selectedIcon: Icon(Icons.medical_services), label: 'Services'),
          NavigationDestination(icon: Icon(Icons.favorite_outline), selectedIcon: Icon(Icons.favorite), label: 'Wellness'),
          NavigationDestination(icon: Icon(Icons.shield_outlined), selectedIcon: Icon(Icons.shield), label: 'Insurance'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class ServiceTileData {
  final String label;
  final IconData icon;
  final Color color;
  final Widget Function() page;
  const ServiceTileData(this.label, this.icon, this.color, this.page);
}

final serviceTiles = <ServiceTileData>[
  ServiceTileData('Doctor\nConsult', Icons.video_call_outlined, const Color(0xFF2E7DFF), () => const DoctorListScreen()),
  ServiceTileData('Lab\nTests', Icons.biotech_outlined, const Color(0xFFE5484D), () => const LabTestsScreen()),
  ServiceTileData('Pharmacy', Icons.local_pharmacy_outlined, const Color(0xFF2EAD5B), () => const PharmacyScreen()),
  ServiceTileData('Health\nCheckup', Icons.assignment_turned_in_outlined, const Color(0xFFF2A007), () => const HealthCheckupScreen()),
  ServiceTileData('Vision\nCare', Icons.visibility_outlined, const Color(0xFF00A8E8), () => const ProviderBookingScreen(kind: ProviderKind.vision)),
  ServiceTileData('Dental\nCare', Icons.mood_outlined, const Color(0xFF9575CD), () => const ProviderBookingScreen(kind: ProviderKind.dental)),
  ServiceTileData('Claims', Icons.receipt_long_outlined, const Color(0xFF0B8A7A), () => const ClaimsListScreen()),
  ServiceTileData('Programs', Icons.emoji_events_outlined, const Color(0xFFFF8A50), () => const ProgramsScreen()),
];

class HomeTab extends StatelessWidget {
  final ValueChanged<int> onNavigate;
  const HomeTab({super.key, required this.onNavigate});

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final u = store.user!;
        final steps = store.todaySteps;
        final next = store.upcomingAppointments.isEmpty ? null : store.upcomingAppointments.first;
        final last = store.lastSleep;
        final tip = healthTips[DateTime.now().day % healthTips.length];
        return SafeArea(
          child: RefreshIndicator(
            onRefresh: () async => store.refresh(),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.primary,
                      child: Text(u.initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_greeting, style: const TextStyle(color: AppColors.muted)),
                          Text(u.firstName, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: () => push(context, const NotificationsScreen()),
                      icon: const Icon(Icons.notifications_none_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Activity card
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => push(context, const StepsScreen()),
                  child: Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [Color(0xFF13B39E), AppColors.primaryDark]),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        ProgressRing(
                          progress: steps / store.stepGoal,
                          size: 96,
                          color: Colors.white,
                          child: const Icon(Icons.directions_walk_rounded, color: Colors.white, size: 34),
                        ),
                        const SizedBox(width: 18),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Today\'s steps', style: TextStyle(color: Colors.white70)),
                              Text(fmtNum.format(steps),
                                  style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800)),
                              Text('Goal ${fmtNum.format(store.stepGoal)}',
                                  style: const TextStyle(color: Colors.white70)),
                              const SizedBox(height: 6),
                              Text(
                                  '${StepService.distanceKm(steps).toStringAsFixed(2)} km  •  ${StepService.calories(steps).round()} kcal',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _MiniStat(
                        icon: Icons.bedtime_outlined,
                        color: AppColors.sleep,
                        label: 'Last sleep',
                        value: store.sleepStartedAt != null
                            ? 'Sleeping…'
                            : last == null
                                ? 'Log sleep'
                                : fmtHours(last.hours),
                        onTap: () => push(context, const SleepScreen()),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _MiniStat(
                        icon: Icons.water_drop_outlined,
                        color: AppColors.water,
                        label: 'Water',
                        value: '${store.todayWater}/${store.waterGoal} glasses',
                        onTap: () => push(context, const WaterScreen()),
                      ),
                    ),
                  ],
                ),
                const SectionTitle('Our services'),
                GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 8,
                  childAspectRatio: 0.78,
                  children: serviceTiles
                      .map((s) => InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => push(context, s.page()),
                            child: Column(
                              children: [
                                Container(
                                  width: 58,
                                  height: 58,
                                  decoration: BoxDecoration(
                                      color: Colors.white, borderRadius: BorderRadius.circular(16)),
                                  child: Icon(s.icon, color: s.color, size: 28),
                                ),
                                const SizedBox(height: 6),
                                Text(s.label,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, height: 1.2)),
                              ],
                            ),
                          ))
                      .toList(),
                ),
                SectionTitle('Upcoming',
                    action: 'View all', onAction: () => push(context, const AppointmentsScreen())),
                if (next == null)
                  Card(
                    child: ListTile(
                      leading: const IconBadge(Icons.event_available_outlined, AppColors.primary),
                      title: const Text('No upcoming appointments'),
                      subtitle: const Text('Book a consultation or test in seconds'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => push(context, const DoctorListScreen()),
                    ),
                  )
                else
                  AppointmentCard(appt: next),
                if (u.isCorporate) ...[
                  const SizedBox(height: 12),
                  Card(
                    color: const Color(0xFFFFF4E5),
                    child: ListTile(
                      leading: const IconBadge(Icons.assignment_turned_in_outlined, AppColors.warning),
                      title: const Text('Your Annual Health Checkup', style: TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('Sponsored by ${u.company}. Book now at no cost.'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => push(context, const HealthCheckupScreen()),
                    ),
                  ),
                ],
                const SectionTitle('Health tip of the day'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const IconBadge(Icons.lightbulb_outline, AppColors.accent),
                        const SizedBox(width: 12),
                        Expanded(child: Text(tip, style: const TextStyle(height: 1.4))),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label, value;
  final VoidCallback onTap;
  const _MiniStat(
      {required this.icon, required this.color, required this.label, required this.value, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              IconBadge(icon, color, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                    Text(value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ServicesTab extends StatelessWidget {
  const ServicesTab({super.key});
  @override
  Widget build(BuildContext context) {
    final items = [
      (Icons.video_call_outlined, const Color(0xFF2E7DFF), 'Doctor Consultation', 'Video or in-clinic with top doctors', () => const DoctorListScreen()),
      (Icons.biotech_outlined, const Color(0xFFE5484D), 'Lab Tests', 'Home sample collection, reports in 24–48 hrs', () => const LabTestsScreen()),
      (Icons.local_pharmacy_outlined, const Color(0xFF2EAD5B), 'Pharmacy', 'Medicines delivered to your door', () => const PharmacyScreen()),
      (Icons.assignment_turned_in_outlined, const Color(0xFFF2A007), 'Health Checkup', 'Annual & preventive health checkups', () => const HealthCheckupScreen()),
      (Icons.visibility_outlined, const Color(0xFF00A8E8), 'Vision Care', 'Eye tests and spectacles at partner stores', () => const ProviderBookingScreen(kind: ProviderKind.vision)),
      (Icons.mood_outlined, const Color(0xFF9575CD), 'Dental Care', 'Check-ups and cleaning at partner clinics', () => const ProviderBookingScreen(kind: ProviderKind.dental)),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Services')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: _QuickLink(Icons.event_note_outlined, 'My Appointments', () => push(context, const AppointmentsScreen())),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickLink(Icons.shopping_bag_outlined, 'My Orders', () => push(context, const OrdersScreen())),
              ),
            ],
          ),
          const SectionTitle('Book a service'),
          ...items.map((i) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Card(
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: IconBadge(i.$1, i.$2, size: 48),
                    title: Text(i.$3, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(i.$4),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => push(context, i.$5()),
                  ),
                ),
              )),
        ],
      ),
    );
  }
}

class _QuickLink extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickLink(this.icon, this.label, this.onTap);
  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
          child: Column(
            children: [
              Icon(icon, color: AppColors.primary, size: 28),
              const SizedBox(height: 6),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final items = <(IconData, Color, String, String)>[];
    for (final a in store.upcomingAppointments.take(3)) {
      items.add((Icons.event, AppColors.steps, '${a.category} on ${fmtDay.format(a.dateTime)}',
          '${a.title} at ${fmtTime.format(a.dateTime)}'));
    }
    for (final c in store.claims.take(3)) {
      items.add((Icons.receipt_long, AppColors.primary, 'Claim ${c.id}: ${c.status}',
          '${money.format(c.amount)} for ${c.patient}'));
    }
    for (final o in store.orders.where((o) => o.status != 'Delivered' && o.status != 'Cancelled').take(3)) {
      items.add((Icons.local_shipping_outlined, AppColors.success, 'Order ${o.id} is ${o.status}',
          '${o.items.length} item(s) • ${money.format(o.total)}'));
    }
    if (store.todaySteps < store.stepGoal) {
      items.add((Icons.directions_walk, AppColors.accent, 'Keep moving!',
          '${fmtNum.format(store.stepGoal - store.todaySteps)} steps to reach today\'s goal'));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: items.isEmpty
          ? const EmptyState(icon: Icons.notifications_none, title: 'All caught up', message: 'You have no new notifications.')
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) => Card(
                child: ListTile(
                  leading: IconBadge(items[i].$1, items[i].$2),
                  title: Text(items[i].$3, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(items[i].$4),
                ),
              ),
            ),
    );
  }
}

/// Reusable appointment card used on Home and in My Appointments.
class AppointmentCard extends StatelessWidget {
  final Appointment appt;
  const AppointmentCard({super.key, required this.appt});

  IconData get icon {
    switch (appt.category) {
      case 'Lab Test':
        return Icons.biotech_outlined;
      case 'Health Checkup':
        return Icons.assignment_turned_in_outlined;
      case 'Vision Care':
        return Icons.visibility_outlined;
      case 'Dental Care':
        return Icons.mood_outlined;
    }
    return appt.mode == 'Video' ? Icons.video_call_outlined : Icons.local_hospital_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final status = appt.status == ApptStatus.cancelled
        ? 'Cancelled'
        : appt.isUpcoming
            ? 'Upcoming'
            : 'Completed';
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => push(context, AppointmentDetailScreen(id: appt.id)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              IconBadge(icon, AppColors.primary, size: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(appt.title,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text('${appt.category} • ${appt.mode}',
                        style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                    const SizedBox(height: 6),
                    Row(children: [
                      const Icon(Icons.schedule, size: 14, color: AppColors.muted),
                      const SizedBox(width: 4),
                      Text(fmtDateTime.format(appt.dateTime), style: const TextStyle(fontSize: 13)),
                    ]),
                  ],
                ),
              ),
              StatusChip(status),
            ],
          ),
        ),
      ),
    );
  }
}
