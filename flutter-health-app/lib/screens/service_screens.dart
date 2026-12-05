import 'package:flutter/material.dart';

import '../data/catalog.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'main_shell.dart';

// ============================================================ Doctors

class DoctorListScreen extends StatefulWidget {
  const DoctorListScreen({super.key});
  @override
  State<DoctorListScreen> createState() => _DoctorListScreenState();
}

class _DoctorListScreenState extends State<DoctorListScreen> {
  String _spec = 'All';
  String _q = '';
  bool _videoOnly = false;

  @override
  Widget build(BuildContext context) {
    final list = doctors.where((d) {
      if (_spec != 'All' && d.specialty != _spec) return false;
      if (_videoOnly && !d.video) return false;
      final q = _q.toLowerCase();
      return q.isEmpty || d.name.toLowerCase().contains(q) || d.specialty.toLowerCase().contains(q);
    }).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Doctor Consultation')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                  hintText: 'Search doctors or specialties', prefixIcon: Icon(Icons.search)),
              onChanged: (v) => setState(() => _q = v),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                FilterChip(
                  label: const Text('Video consult'),
                  avatar: const Icon(Icons.videocam_outlined, size: 18),
                  selected: _videoOnly,
                  onSelected: (v) => setState(() => _videoOnly = v),
                ),
                const SizedBox(width: 8),
                ...specialties.map((s) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(s),
                        selected: _spec == s,
                        onSelected: (_) => setState(() => _spec = s),
                      ),
                    )),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? const EmptyState(
                    icon: Icons.search_off, title: 'No doctors found', message: 'Try a different specialty or search.')
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => DoctorCard(doctor: list[i]),
                  ),
          ),
        ],
      ),
    );
  }
}

class DoctorAvatar extends StatelessWidget {
  final Doctor doctor;
  final double size;
  const DoctorAvatar(this.doctor, {super.key, this.size = 56});
  @override
  Widget build(BuildContext context) {
    final parts = doctor.name.replaceAll(RegExp(r'^(Dr\.|Ms\.|Mr\.)\s*'), '').split(' ');
    final initials = parts.take(2).map((p) => p[0]).join();
    final colors = [AppColors.steps, AppColors.sleep, AppColors.primary, AppColors.accent, AppColors.water];
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: colors[doctor.id.hashCode % colors.length].withOpacity(0.15),
      child: Text(initials,
          style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: size * 0.32,
              color: colors[doctor.id.hashCode % colors.length])),
    );
  }
}

class DoctorCard extends StatelessWidget {
  final Doctor doctor;
  const DoctorCard({super.key, required this.doctor});
  @override
  Widget build(BuildContext context) {
    final d = doctor;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DoctorAvatar(d),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      Text(d.specialty, style: const TextStyle(color: AppColors.primary)),
                      Text('${d.qualification} • ${d.experience} yrs exp',
                          style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                      const SizedBox(height: 4),
                      Row(children: [
                        const Icon(Icons.star_rounded, size: 16, color: AppColors.warning),
                        Text(' ${d.rating}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(width: 10),
                        if (d.video) ...[
                          const Icon(Icons.videocam_outlined, size: 16, color: AppColors.muted),
                          const Text(' Video', style: TextStyle(color: AppColors.muted, fontSize: 12)),
                        ],
                      ]),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text('${money.format(d.fee)} consultation fee',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size(110, 40)),
                  onPressed: () => push(context, DoctorBookingScreen(doctor: d)),
                  child: const Text('Book'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class DoctorBookingScreen extends StatefulWidget {
  final Doctor doctor;
  const DoctorBookingScreen({super.key, required this.doctor});
  @override
  State<DoctorBookingScreen> createState() => _DoctorBookingScreenState();
}

class _DoctorBookingScreenState extends State<DoctorBookingScreen> {
  late String _mode = widget.doctor.video ? 'Video' : 'In-clinic';
  DateTime _date = DateTime.now();
  String? _slot;
  late String _patient = store.patients.first;
  final _notes = TextEditingController();

  Future<void> _book() async {
    if (_slot == null) {
      showSnack(context, 'Please choose a time slot', error: true);
      return;
    }
    final d = widget.doctor;
    final when = SlotPicker.combine(_date, _slot!);
    if (store.upcomingAppointments.any((a) => a.dateTime == when && a.patient == _patient)) {
      showSnack(context, '$_patient already has a booking at this time', error: true);
      return;
    }
    final fee = store.user!.isCorporate ? 0.0 : d.fee;
    await store.addAppointment(Appointment(
      id: newId('APT'),
      category: 'Doctor Consultation',
      title: d.name,
      provider: d.mode(_mode),
      patient: _patient,
      mode: _mode,
      dateTime: when,
      amount: fee,
      notes: _notes.text.trim(),
    ));
    if (!mounted) return;
    push(
      context,
      SuccessScreen(
        title: 'Appointment confirmed',
        message: _mode == 'Video'
            ? 'You can join the video call from My Appointments 10 minutes before the slot.'
            : 'Please reach the clinic 10 minutes before your slot.',
        details: [
          InfoRow('Doctor', d.name),
          InfoRow('Patient', _patient),
          InfoRow('When', fmtDateTime.format(when)),
          InfoRow('Mode', _mode),
          InfoRow('Amount', fee == 0 ? 'Covered by employer' : money.format(fee), bold: true),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.doctor;
    final fee = store.user!.isCorporate ? 0.0 : d.fee;
    return Scaffold(
      appBar: AppBar(title: const Text('Book appointment')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(children: [
                    DoctorAvatar(d, size: 64),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(d.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
                        Text(d.specialty, style: const TextStyle(color: AppColors.primary)),
                        Text(d.qualification, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                      ]),
                    ),
                  ]),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _Stat('${d.experience}+ yrs', 'Experience'),
                      _Stat('${d.rating} ★', 'Rating'),
                      _Stat(money.format(d.fee), 'Fee'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  InfoRow('Clinic', d.clinic),
                  InfoRow('Languages', d.languages),
                ],
              ),
            ),
          ),
          const SectionTitle('Consultation type'),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(
                  value: 'Video', label: const Text('Video'), icon: const Icon(Icons.videocam_outlined), enabled: d.video),
              const ButtonSegment(value: 'In-clinic', label: Text('In-clinic'), icon: Icon(Icons.local_hospital_outlined)),
            ],
            selected: {_mode},
            onSelectionChanged: (s) => setState(() => _mode = s.first),
          ),
          const SectionTitle('Patient'),
          DropdownButtonFormField<String>(
            value: _patient,
            isExpanded: true,
            items: store.patients.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
            onChanged: (v) => setState(() => _patient = v!),
          ),
          const SectionTitle('Select date'),
          DateStrip(selected: _date, onChanged: (d) => setState(() {
                _date = d;
                _slot = null;
              })),
          const SectionTitle('Available slots'),
          SlotPicker(date: _date, selected: _slot, onChanged: (s) => setState(() => _slot = s)),
          const SectionTitle('Symptoms / notes (optional)'),
          TextField(
            controller: _notes,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'Describe your symptoms for the doctor'),
          ),
          const SizedBox(height: 90),
        ],
      ),
      bottomSheet: _BottomBar(
        label: fee == 0 ? 'Covered by employer' : money.format(fee),
        button: 'Confirm booking',
        onPressed: _book,
      ),
    );
  }
}

extension on Doctor {
  String mode(String m) => m == 'Video' ? 'Video consultation' : clinic;
}

class _Stat extends StatelessWidget {
  final String value, label;
  const _Stat(this.value, this.label);
  @override
  Widget build(BuildContext context) => Column(children: [
        Text(value, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 12)),
      ]);
}

class _BottomBar extends StatelessWidget {
  final String label;
  final String button;
  final VoidCallback? onPressed;
  const _BottomBar({required this.label, required this.button, required this.onPressed});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Color(0x14000000), blurRadius: 12, offset: Offset(0, -2))],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total', style: TextStyle(color: AppColors.muted, fontSize: 12)),
                  Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
                ],
              ),
            ),
            SizedBox(width: 180, child: FilledButton(onPressed: onPressed, child: Text(button))),
          ],
        ),
      ),
    );
  }
}

// ============================================================ Lab tests

class LabTestsScreen extends StatefulWidget {
  const LabTestsScreen({super.key});
  @override
  State<LabTestsScreen> createState() => _LabTestsScreenState();
}

class _LabTestsScreenState extends State<LabTestsScreen> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final filtered = labTests.where((t) => t.name.toLowerCase().contains(_q.toLowerCase())).toList();
        final packages = filtered.where((t) => t.isPackage).toList();
        final tests = filtered.where((t) => !t.isPackage).toList();
        return Scaffold(
          appBar: AppBar(title: const Text('Lab Tests')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
            children: [
              TextField(
                decoration: const InputDecoration(hintText: 'Search tests & packages', prefixIcon: Icon(Icons.search)),
                onChanged: (v) => setState(() => _q = v),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.08), borderRadius: BorderRadius.circular(14)),
                child: const Row(children: [
                  Icon(Icons.home_work_outlined, color: AppColors.primary),
                  SizedBox(width: 10),
                  Expanded(child: Text('Free home sample collection • NABL certified labs • Digital reports')),
                ]),
              ),
              if (packages.isNotEmpty) const SectionTitle('Health packages'),
              ...packages.map((t) => _LabTile(t)),
              if (tests.isNotEmpty) const SectionTitle('Individual tests'),
              ...tests.map((t) => _LabTile(t)),
              if (filtered.isEmpty)
                const EmptyState(icon: Icons.search_off, title: 'No tests found', message: 'Try another name.'),
            ],
          ),
          bottomSheet: store.labCart.isEmpty
              ? null
              : _BottomBar(
                  label: '${store.labCart.length} item(s) • ${money.format(store.labTotal)}',
                  button: 'Continue',
                  onPressed: () => push(context, const LabCheckoutScreen()),
                ),
        );
      },
    );
  }
}

class _LabTile extends StatelessWidget {
  final LabTest t;
  const _LabTile(this.t);
  @override
  Widget build(BuildContext context) {
    final inCart = store.labCart.any((c) => c.id == t.id);
    final off = ((1 - t.price / t.mrp) * 100).round();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
              const SizedBox(height: 4),
              Text(t.description, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
              const SizedBox(height: 8),
              Wrap(spacing: 12, children: [
                _tag(Icons.science_outlined, '${t.parameters} parameters'),
                _tag(Icons.access_time, 'Report in ${t.tat}'),
                if (t.fasting) _tag(Icons.no_food_outlined, 'Fasting required'),
              ]),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(money.format(t.price), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(width: 6),
                  Text(money.format(t.mrp),
                      style: const TextStyle(color: AppColors.muted, decoration: TextDecoration.lineThrough)),
                  const SizedBox(width: 6),
                  Text('$off% off', style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  inCart
                      ? OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(minimumSize: const Size(100, 38)),
                          onPressed: () => store.removeFromLabCart(t.id),
                          icon: const Icon(Icons.check, size: 18),
                          label: const Text('Added'),
                        )
                      : FilledButton(
                          style: FilledButton.styleFrom(minimumSize: const Size(100, 38)),
                          onPressed: () => store.addToLabCart(CartItem(id: t.id, name: t.name, price: t.price)),
                          child: const Text('Add'),
                        ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tag(IconData i, String s) => Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(i, size: 14, color: AppColors.muted),
        const SizedBox(width: 3),
        Text(s, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
      ]);
}

class LabCheckoutScreen extends StatefulWidget {
  const LabCheckoutScreen({super.key});
  @override
  State<LabCheckoutScreen> createState() => _LabCheckoutScreenState();
}

class _LabCheckoutScreenState extends State<LabCheckoutScreen> {
  late String _patient = store.patients.first;
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  String? _slot;
  final _address = TextEditingController();
  final _pin = TextEditingController();
  final _form = GlobalKey<FormState>();
  static const _slots = ['06:00 AM', '07:00 AM', '08:00 AM', '09:00 AM', '10:00 AM', '11:00 AM', '04:00 PM', '05:00 PM'];

  Future<void> _book() async {
    if (!_form.currentState!.validate()) return;
    if (_slot == null) {
      showSnack(context, 'Please choose a collection slot', error: true);
      return;
    }
    final when = SlotPicker.combine(_date, _slot!);
    final names = store.labCart.map((c) => c.name).toList();
    final total = store.labTotal;
    await store.addAppointment(Appointment(
      id: newId('LAB'),
      category: 'Lab Test',
      title: names.length == 1 ? names.first : '${names.first} + ${names.length - 1} more',
      provider: 'Home collection – ${_address.text.trim()}, ${_pin.text.trim()}',
      patient: _patient,
      mode: 'Home collection',
      dateTime: when,
      amount: total,
      notes: names.join(', '),
    ));
    await store.clearLabCart();
    if (!mounted) return;
    push(
        context,
        SuccessScreen(
          title: 'Lab test booked',
          message: 'A phlebotomist will visit your address during the selected slot.',
          details: [
            InfoRow('Patient', _patient),
            InfoRow('Collection', fmtDateTime.format(when)),
            InfoRow('Tests', '${names.length}'),
            InfoRow('Amount payable', money.format(total), bold: true),
          ],
        ));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Book lab test')),
        body: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
            children: [
              const SectionTitle('Selected tests'),
              Card(
                child: Column(
                  children: store.labCart
                      .map((c) => ListTile(
                            title: Text(c.name),
                            subtitle: Text(money.format(c.price)),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                              onPressed: () async {
                                await store.removeFromLabCart(c.id);
                                if (store.labCart.isEmpty && context.mounted) Navigator.pop(context);
                              },
                            ),
                          ))
                      .toList(),
                ),
              ),
              const SectionTitle('Patient'),
              DropdownButtonFormField<String>(
                value: _patient,
                isExpanded: true,
                items: store.patients.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
                onChanged: (v) => setState(() => _patient = v!),
              ),
              const SectionTitle('Collection address'),
              TextFormField(
                controller: _address,
                maxLines: 2,
                decoration: const InputDecoration(hintText: 'House no., street, area, city'),
                validator: (v) => (v ?? '').trim().length < 8 ? 'Enter the full address' : null,
              ),
              const SizedBox(height: 10),
              TextFormField(
                controller: _pin,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(hintText: 'PIN code', counterText: ''),
                validator: (v) => RegExp(r'^[1-9]\d{5}$').hasMatch((v ?? '').trim()) ? null : 'Enter a valid 6-digit PIN',
              ),
              const SectionTitle('Collection date'),
              DateStrip(
                  selected: _date,
                  startOffset: 0,
                  onChanged: (d) => setState(() {
                        _date = d;
                        _slot = null;
                      })),
              const SectionTitle('Collection slot'),
              SlotPicker(date: _date, selected: _slot, slots: _slots, onChanged: (s) => setState(() => _slot = s)),
              if (labTests.any((t) => store.labCart.any((c) => c.id == t.id) && t.fasting))
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: AppColors.warning.withOpacity(0.12), borderRadius: BorderRadius.circular(12)),
                    child: const Row(children: [
                      Icon(Icons.no_food_outlined, color: AppColors.warning),
                      SizedBox(width: 10),
                      Expanded(child: Text('Some tests need 10–12 hours of fasting. Water is allowed.')),
                    ]),
                  ),
                ),
            ],
          ),
        ),
        bottomSheet: _BottomBar(label: money.format(store.labTotal), button: 'Book now', onPressed: _book),
      ),
    );
  }
}

// ============================================================ Pharmacy

class PharmacyScreen extends StatefulWidget {
  const PharmacyScreen({super.key});
  @override
  State<PharmacyScreen> createState() => _PharmacyScreenState();
}

class _PharmacyScreenState extends State<PharmacyScreen> {
  String _cat = 'All';
  String _q = '';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final list = medicines
            .where((m) =>
                (_cat == 'All' || m.category == _cat) && m.name.toLowerCase().contains(_q.toLowerCase()))
            .toList();
        final count = store.pharmacyCart.fold<int>(0, (s, c) => s + c.qty);
        return Scaffold(
          appBar: AppBar(
            title: const Text('Pharmacy'),
            actions: [
              IconButton(
                onPressed: () => push(context, const OrdersScreen()),
                icon: const Icon(Icons.receipt_long_outlined),
                tooltip: 'My orders',
              ),
              IconButton(
                onPressed: () => push(context, const PharmacyCartScreen()),
                icon: Badge(
                  isLabelVisible: count > 0,
                  label: Text('$count'),
                  child: const Icon(Icons.shopping_cart_outlined),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: TextField(
                  decoration: const InputDecoration(hintText: 'Search medicines & products', prefixIcon: Icon(Icons.search)),
                  onChanged: (v) => setState(() => _q = v),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: medicineCategories
                      .map((c) => Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                                label: Text(c), selected: _cat == c, onSelected: (_) => setState(() => _cat = c)),
                          ))
                      .toList(),
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? const EmptyState(icon: Icons.search_off, title: 'Nothing found', message: 'Try another search.')
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                        itemCount: list.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) => _MedicineTile(list[i]),
                      ),
              ),
            ],
          ),
          bottomSheet: count == 0
              ? null
              : _BottomBar(
                  label: '$count item(s) • ${money.format(store.pharmacyTotal)}',
                  button: 'View cart',
                  onPressed: () => push(context, const PharmacyCartScreen()),
                ),
        );
      },
    );
  }
}

class _MedicineTile extends StatelessWidget {
  final Medicine m;
  const _MedicineTile(this.m);
  @override
  Widget build(BuildContext context) {
    final qty = store.pharmacyQty(m.id);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const IconBadge(Icons.medication_outlined, AppColors.success, size: 52),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(m.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  Text('${m.pack} • ${m.maker}', style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                  const SizedBox(height: 4),
                  Row(children: [
                    Text(money.format(m.price), style: const TextStyle(fontWeight: FontWeight.w800)),
                    const SizedBox(width: 6),
                    Text(money.format(m.mrp),
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 12, decoration: TextDecoration.lineThrough)),
                    if (m.rxRequired) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                            color: AppColors.danger.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
                        child: const Text('Rx', style: TextStyle(color: AppColors.danger, fontSize: 11, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ]),
                ],
              ),
            ),
            qty == 0
                ? FilledButton(
                    style: FilledButton.styleFrom(minimumSize: const Size(72, 36)),
                    onPressed: () => store.addToPharmacyCart(CartItem(id: m.id, name: m.name, price: m.price)),
                    child: const Text('Add'),
                  )
                : QtyStepper(
                    qty: qty,
                    onMinus: () => store.changePharmacyQty(m.id, -1),
                    onPlus: () => store.changePharmacyQty(m.id, 1),
                  ),
          ],
        ),
      ),
    );
  }
}

class QtyStepper extends StatelessWidget {
  final int qty;
  final VoidCallback onMinus, onPlus;
  const QtyStepper({super.key, required this.qty, required this.onMinus, required this.onPlus});
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(border: Border.all(color: AppColors.primary), borderRadius: BorderRadius.circular(10)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        InkWell(onTap: onMinus, child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.remove, size: 18))),
        Text('$qty', style: const TextStyle(fontWeight: FontWeight.w700)),
        InkWell(
            onTap: qty >= 10 ? null : onPlus,
            child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.add, size: 18))),
      ]),
    );
  }
}

class PharmacyCartScreen extends StatefulWidget {
  const PharmacyCartScreen({super.key});
  @override
  State<PharmacyCartScreen> createState() => _PharmacyCartScreenState();
}

class _PharmacyCartScreenState extends State<PharmacyCartScreen> {
  final _address = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _rx = false;

  bool get _needsRx =>
      store.pharmacyCart.any((c) => medicines.any((m) => m.id == c.id && m.rxRequired));

  double get _delivery => store.pharmacyTotal >= 499 ? 0 : 49;

  Future<void> _order() async {
    if (!_form.currentState!.validate()) return;
    if (_needsRx && !_rx) {
      showSnack(context, 'Some items need a valid prescription', error: true);
      return;
    }
    final total = store.pharmacyTotal + _delivery;
    final o = await store.placeOrder(_address.text.trim(), _rx, total);
    if (!mounted) return;
    push(
        context,
        SuccessScreen(
          title: 'Order placed',
          message: 'Your medicines will be delivered within 24 hours.',
          details: [
            InfoRow('Order ID', o.id),
            InfoRow('Items', '${o.items.length}'),
            InfoRow('Payment', 'Cash / UPI on delivery'),
            InfoRow('Total', money.format(o.total), bold: true),
          ],
        ));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        if (store.pharmacyCart.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Cart')),
            body: EmptyState(
              icon: Icons.shopping_cart_outlined,
              title: 'Your cart is empty',
              message: 'Add medicines and health products to place an order.',
              actionLabel: 'Browse pharmacy',
              onAction: () => Navigator.pop(context),
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(title: const Text('Cart')),
          body: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
              children: [
                Card(
                  child: Column(
                    children: store.pharmacyCart
                        .map((c) => ListTile(
                              title: Text(c.name),
                              subtitle: Text('${money.format(c.price)} each'),
                              trailing: QtyStepper(
                                qty: c.qty,
                                onMinus: () => store.changePharmacyQty(c.id, -1),
                                onPlus: () => store.changePharmacyQty(c.id, 1),
                              ),
                            ))
                        .toList(),
                  ),
                ),
                if (_needsRx) ...[
                  const SectionTitle('Prescription'),
                  Card(
                    child: CheckboxListTile(
                      value: _rx,
                      onChanged: (v) => setState(() => _rx = v ?? false),
                      title: const Text('I have a valid prescription'),
                      subtitle: const Text('The delivery partner will verify it at the time of delivery.'),
                    ),
                  ),
                ],
                const SectionTitle('Delivery address'),
                TextFormField(
                  controller: _address,
                  maxLines: 3,
                  decoration: const InputDecoration(hintText: 'House no., street, area, city, PIN'),
                  validator: (v) => (v ?? '').trim().length < 10 ? 'Enter the full delivery address' : null,
                ),
                const SectionTitle('Bill details'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      InfoRow('Item total', money.format(store.pharmacyTotal)),
                      InfoRow('Delivery', _delivery == 0 ? 'FREE' : money.format(_delivery)),
                      const Divider(),
                      InfoRow('To pay', money.format(store.pharmacyTotal + _delivery), bold: true),
                      if (_delivery > 0)
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: Text('Free delivery on orders above ₹499',
                              style: TextStyle(color: AppColors.success, fontSize: 12)),
                        ),
                    ]),
                  ),
                ),
              ],
            ),
          ),
          bottomSheet: _BottomBar(
              label: money.format(store.pharmacyTotal + _delivery), button: 'Place order', onPressed: _order),
        );
      },
    );
  }
}

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('My Orders')),
        body: store.orders.isEmpty
            ? EmptyState(
                icon: Icons.shopping_bag_outlined,
                title: 'No orders yet',
                message: 'Your pharmacy orders will appear here.',
                actionLabel: 'Order medicines',
                onAction: () => push(context, const PharmacyScreen()),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: store.orders.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final o = store.orders[i];
                  return Card(
                    child: ExpansionTile(
                      shape: const Border(),
                      leading: const IconBadge(Icons.local_pharmacy_outlined, AppColors.success),
                      title: Text(o.id, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${fmtDateTime.format(o.date)}\n${money.format(o.total)}'),
                      trailing: StatusChip(o.status),
                      childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      children: [
                        ...o.items.map((c) => InfoRow('${c.name} × ${c.qty}', money.format(c.price * c.qty))),
                        InfoRow('Deliver to', o.address),
                        if (o.status == 'Placed')
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: () async {
                                if (await confirmDialog(context, 'Cancel order?', 'This order will be cancelled.',
                                    confirm: 'Cancel order', danger: true)) {
                                  store.cancelOrder(o.id);
                                }
                              },
                              child: const Text('Cancel order', style: TextStyle(color: AppColors.danger)),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}

// ============================================================ Health checkup

class HealthCheckupScreen extends StatefulWidget {
  const HealthCheckupScreen({super.key});
  @override
  State<HealthCheckupScreen> createState() => _HealthCheckupScreenState();
}

class _HealthCheckupScreenState extends State<HealthCheckupScreen> {
  CheckupPackage _pkg = checkupPackages.first;
  late String _patient = store.patients.first;
  String _centre = diagnosticCentres.first;
  DateTime _date = DateTime.now().add(const Duration(days: 2));
  String? _slot;
  static const _slots = ['07:00 AM', '08:00 AM', '09:00 AM', '10:00 AM'];

  double get _price => _pkg.corporateFree && store.user!.isCorporate ? 0 : _pkg.price;

  Future<void> _book() async {
    if (_slot == null) {
      showSnack(context, 'Please choose a time slot', error: true);
      return;
    }
    final when = SlotPicker.combine(_date, _slot!);
    await store.addAppointment(Appointment(
      id: newId('AHC'),
      category: 'Health Checkup',
      title: _pkg.name,
      provider: _centre,
      patient: _patient,
      mode: 'At centre',
      dateTime: when,
      amount: _price,
      notes: 'Please come fasting (10–12 hrs). Carry a photo ID.',
    ));
    if (!mounted) return;
    push(
        context,
        SuccessScreen(
          title: 'Health checkup booked',
          message: 'Please come fasting for 10–12 hours and carry a photo ID.',
          details: [
            InfoRow('Package', _pkg.name),
            InfoRow('Patient', _patient),
            InfoRow('Centre', _centre),
            InfoRow('When', fmtDateTime.format(when)),
            InfoRow('Amount', _price == 0 ? 'Sponsored' : money.format(_price), bold: true),
          ],
        ));
  }

  @override
  Widget build(BuildContext context) {
    final corporate = store.user!.isCorporate;
    return Scaffold(
      appBar: AppBar(title: const Text('Health Checkup')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          const SectionTitle('Choose a package'),
          ...checkupPackages.map((p) {
            final free = p.corporateFree && corporate;
            final sel = p.id == _pkg.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: sel ? AppColors.primary : Colors.transparent, width: 2),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() => _pkg = p),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(sel ? Icons.radio_button_checked : Icons.radio_button_off,
                            color: sel ? AppColors.primary : AppColors.muted),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                            const SizedBox(height: 4),
                            Text(p.description, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                            const SizedBox(height: 6),
                            Row(children: [
                              Text('${p.tests} tests', style: const TextStyle(fontSize: 12)),
                              const Spacer(),
                              Text(free ? 'FREE' : money.format(p.price),
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800, color: free ? AppColors.success : AppColors.text)),
                            ]),
                          ]),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
          const SectionTitle('Patient'),
          DropdownButtonFormField<String>(
            value: _patient,
            isExpanded: true,
            items: store.patients.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
            onChanged: (v) => setState(() => _patient = v!),
          ),
          const SectionTitle('Diagnostic centre'),
          DropdownButtonFormField<String>(
            value: _centre,
            isExpanded: true,
            items: diagnosticCentres.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
            onChanged: (v) => setState(() => _centre = v!),
          ),
          const SectionTitle('Date'),
          DateStrip(
              selected: _date,
              startOffset: 1,
              days: 14,
              onChanged: (d) => setState(() {
                    _date = d;
                    _slot = null;
                  })),
          const SectionTitle('Time slot'),
          SlotPicker(date: _date, selected: _slot, slots: _slots, onChanged: (s) => setState(() => _slot = s)),
        ],
      ),
      bottomSheet: _BottomBar(
          label: _price == 0 ? 'Sponsored' : money.format(_price), button: 'Book checkup', onPressed: _book),
    );
  }
}

// ============================================================ Vision & dental

enum ProviderKind { vision, dental }

class ProviderBookingScreen extends StatefulWidget {
  final ProviderKind kind;
  const ProviderBookingScreen({super.key, required this.kind});
  @override
  State<ProviderBookingScreen> createState() => _ProviderBookingScreenState();
}

class _ProviderBookingScreenState extends State<ProviderBookingScreen> {
  ServiceProvider? _provider;
  late String _patient = store.patients.first;
  DateTime _date = DateTime.now().add(const Duration(days: 1));
  String? _slot;

  bool get _vision => widget.kind == ProviderKind.vision;
  List<ServiceProvider> get _providers => _vision ? visionProviders : dentalProviders;
  String get _category => _vision ? 'Vision Care' : 'Dental Care';

  Future<void> _book() async {
    if (_provider == null) {
      showSnack(context, 'Please choose a clinic', error: true);
      return;
    }
    if (_slot == null) {
      showSnack(context, 'Please choose a time slot', error: true);
      return;
    }
    final when = SlotPicker.combine(_date, _slot!);
    final p = _provider!;
    await store.addAppointment(Appointment(
      id: newId(_vision ? 'EYE' : 'DEN'),
      category: _category,
      title: p.name,
      provider: '${p.name}, ${p.location}',
      patient: _patient,
      mode: 'In-clinic',
      dateTime: when,
      amount: p.price,
      notes: p.offer,
    ));
    if (!mounted) return;
    push(
        context,
        SuccessScreen(
          title: '$_category booked',
          message: 'Show the booking in My Appointments at the clinic reception.',
          details: [
            InfoRow('Clinic', p.name),
            InfoRow('Patient', _patient),
            InfoRow('When', fmtDateTime.format(when)),
            InfoRow('Amount', p.price == 0 ? 'FREE' : money.format(p.price), bold: true),
          ],
        ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_category)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: (_vision ? AppColors.water : AppColors.sleep).withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(children: [
              Icon(_vision ? Icons.visibility_outlined : Icons.mood_outlined,
                  size: 40, color: _vision ? AppColors.water : AppColors.sleep),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _vision
                      ? 'Get your eyes tested at partner clinics and enjoy exclusive discounts on spectacles.'
                      : 'Regular dental check-ups prevent cavities and gum disease. Book at a partner clinic near you.',
                ),
              ),
            ]),
          ),
          const SectionTitle('Choose a clinic'),
          ..._providers.map((p) {
            final sel = _provider?.id == p.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: sel ? AppColors.primary : Colors.transparent, width: 2),
                ),
                child: ListTile(
                  onTap: () => setState(() => _provider = p),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  leading: Icon(sel ? Icons.radio_button_checked : Icons.radio_button_off,
                      color: sel ? AppColors.primary : AppColors.muted),
                  title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${p.location}\n${p.offer}'),
                  isThreeLine: true,
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(p.price == 0 ? 'FREE' : money.format(p.price),
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text('★ ${p.rating}', style: const TextStyle(color: AppColors.warning)),
                    ],
                  ),
                ),
              ),
            );
          }),
          const SectionTitle('Patient'),
          DropdownButtonFormField<String>(
            value: _patient,
            isExpanded: true,
            items: store.patients.map((p) => DropdownMenuItem(value: p, child: Text(p))).toList(),
            onChanged: (v) => setState(() => _patient = v!),
          ),
          const SectionTitle('Date'),
          DateStrip(
              selected: _date,
              onChanged: (d) => setState(() {
                    _date = d;
                    _slot = null;
                  })),
          const SectionTitle('Time slot'),
          SlotPicker(date: _date, selected: _slot, onChanged: (s) => setState(() => _slot = s)),
        ],
      ),
      bottomSheet: _BottomBar(
        label: _provider == null ? '—' : (_provider!.price == 0 ? 'FREE' : money.format(_provider!.price)),
        button: 'Book visit',
        onPressed: _book,
      ),
    );
  }
}

// ============================================================ Appointments

class AppointmentsScreen extends StatelessWidget {
  const AppointmentsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) => Scaffold(
          appBar: AppBar(
            title: const Text('My Appointments'),
            bottom: const TabBar(tabs: [Tab(text: 'Upcoming'), Tab(text: 'Past')]),
          ),
          body: TabBarView(children: [
            _list(context, store.upcomingAppointments, true),
            _list(context, store.pastAppointments, false),
          ]),
        ),
      ),
    );
  }

  Widget _list(BuildContext context, List<Appointment> list, bool upcoming) {
    if (list.isEmpty) {
      return EmptyState(
        icon: Icons.event_busy_outlined,
        title: upcoming ? 'No upcoming appointments' : 'No past appointments',
        message: upcoming ? 'Book a doctor, lab test or checkup from Services.' : 'Completed and cancelled bookings show here.',
        actionLabel: upcoming ? 'Book a doctor' : null,
        onAction: upcoming ? () => push(context, const DoctorListScreen()) : null,
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, i) => AppointmentCard(appt: list[i]),
    );
  }
}

class AppointmentDetailScreen extends StatelessWidget {
  final String id;
  const AppointmentDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final a = store.appointments.firstWhere((x) => x.id == id);
        final status = a.status == ApptStatus.cancelled ? 'Cancelled' : (a.isUpcoming ? 'Upcoming' : 'Completed');
        final canJoin = a.mode == 'Video' &&
            a.isUpcoming &&
            a.dateTime.difference(DateTime.now()).inMinutes <= 10;
        return Scaffold(
          appBar: AppBar(title: const Text('Appointment details')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(children: [
                    Row(children: [
                      Expanded(
                          child: Text(a.title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                      StatusChip(status),
                    ]),
                    const Divider(height: 24),
                    InfoRow('Booking ID', a.id),
                    InfoRow('Service', a.category),
                    InfoRow('Patient', a.patient),
                    InfoRow('Date & time', fmtDateTime.format(a.dateTime)),
                    InfoRow('Mode', a.mode),
                    InfoRow('Location', a.provider),
                    InfoRow('Amount', a.amount == 0 ? 'Covered' : money.format(a.amount), bold: true),
                    if (a.notes.isNotEmpty) InfoRow('Notes', a.notes),
                  ]),
                ),
              ),
              const SizedBox(height: 16),
              if (a.isUpcoming) ...[
                if (a.mode == 'Video')
                  FilledButton.icon(
                    onPressed: canJoin
                        ? () => push(context, VideoCallScreen(appt: a))
                        : () => showSnack(context, 'You can join 10 minutes before the appointment time.'),
                    icon: const Icon(Icons.videocam),
                    label: const Text('Join video consultation'),
                  ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    final now = DateTime.now();
                    final d = await showDatePicker(
                        context: context,
                        initialDate: a.dateTime.isAfter(now) ? a.dateTime : now,
                        firstDate: now,
                        lastDate: now.add(const Duration(days: 30)));
                    if (d == null || !context.mounted) return;
                    final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(a.dateTime));
                    if (t == null || !context.mounted) return;
                    final when = DateTime(d.year, d.month, d.day, t.hour, t.minute);
                    if (when.isBefore(DateTime.now())) {
                      showSnack(context, 'Please pick a future time', error: true);
                      return;
                    }
                    await store.rescheduleAppointment(a.id, when);
                    if (context.mounted) showSnack(context, 'Rescheduled to ${fmtDateTime.format(when)}');
                  },
                  icon: const Icon(Icons.edit_calendar_outlined),
                  label: const Text('Reschedule'),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: () async {
                    if (await confirmDialog(context, 'Cancel appointment?',
                        'Any amount paid will be refunded to the original payment method within 5–7 days.',
                        confirm: 'Cancel appointment', danger: true)) {
                      await store.cancelAppointment(a.id);
                    }
                  },
                  child: const Text('Cancel appointment', style: TextStyle(color: AppColors.danger)),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Placeholder video-call screen (real calls would use a WebRTC provider).
class VideoCallScreen extends StatelessWidget {
  final Appointment appt;
  const VideoCallScreen({super.key, required this.appt});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF111A1E),
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(),
            const CircleAvatar(radius: 52, backgroundColor: Colors.white12, child: Icon(Icons.person, size: 60, color: Colors.white70)),
            const SizedBox(height: 16),
            Text(appt.title, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text('Waiting for the doctor to join…', style: TextStyle(color: Colors.white60)),
            const Spacer(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _round(Icons.mic_off_outlined, Colors.white24, () {}),
                _round(Icons.call_end, AppColors.danger, () => Navigator.pop(context)),
                _round(Icons.videocam_off_outlined, Colors.white24, () {}),
              ],
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _round(IconData i, Color c, VoidCallback onTap) => InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: CircleAvatar(radius: 30, backgroundColor: c, child: Icon(i, color: Colors.white)),
      );
}
