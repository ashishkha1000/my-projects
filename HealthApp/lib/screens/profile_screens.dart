import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/catalog.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'insurance_screens.dart';
import 'service_screens.dart';

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final u = store.user!;
        return Scaffold(
          appBar: AppBar(title: const Text('Profile')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: AppColors.primary,
                      child: Text(u.initials,
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(u.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        Text('+91 ${u.phone}', style: const TextStyle(color: AppColors.muted)),
                        Text(u.isCorporate ? '${u.company} • ${u.employeeId}' : 'Individual member',
                            style: const TextStyle(color: AppColors.primary, fontSize: 13)),
                      ]),
                    ),
                    IconButton(
                      onPressed: () => push(context, const EditProfileScreen()),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ]),
                ),
              ),
              const SectionTitle('My health'),
              _Group([
                _Item(Icons.event_note_outlined, 'My appointments', () => push(context, const AppointmentsScreen())),
                _Item(Icons.shopping_bag_outlined, 'My orders', () => push(context, const OrdersScreen())),
                _Item(Icons.receipt_long_outlined, 'My claims', () => push(context, const ClaimsListScreen())),
                _Item(Icons.family_restroom, 'Family members', () => push(context, const FamilyScreen()),
                    trailing: '${store.family.length}'),
              ]),
              const SectionTitle('Account'),
              _Group([
                _Item(Icons.account_balance_outlined, 'Bank details', () => push(context, const BankDetailsScreen()),
                    trailing: store.bank?.masked ?? 'Add'),
                _Item(Icons.badge_outlined, 'Health e-card', () => push(context, const ECardScreen())),
              ]),
              const SectionTitle('Support'),
              _Group([
                _Item(Icons.support_agent, 'Help & support', () => push(context, const HelpScreen())),
                _Item(Icons.info_outline, 'About HealthApp', () => push(context, const AboutScreen())),
              ]),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger),
                onPressed: () async {
                  if (await confirmDialog(context, 'Log out?', 'You can log in again with your mobile number.',
                      confirm: 'Log out', danger: true)) {
                    await store.logout();
                  }
                },
                icon: const Icon(Icons.logout),
                label: const Text('Log out'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Item {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? trailing;
  _Item(this.icon, this.label, this.onTap, {this.trailing});
}

class _Group extends StatelessWidget {
  final List<_Item> items;
  const _Group(this.items);
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            ListTile(
              leading: Icon(items[i].icon, color: AppColors.primary),
              title: Text(items[i].label),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                if (items[i].trailing != null)
                  Text(items[i].trailing!, style: const TextStyle(color: AppColors.muted)),
                const Icon(Icons.chevron_right),
              ]),
              onTap: items[i].onTap,
            ),
            if (i < items.length - 1) const Divider(height: 1, indent: 56),
          ],
        ],
      ),
    );
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});
  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _form = GlobalKey<FormState>();
  final u = store.user!;
  late final _name = TextEditingController(text: u.name);
  late final _email = TextEditingController(text: u.email);
  late final _height = TextEditingController(text: u.heightCm.round().toString());
  late final _weight = TextEditingController(text: u.weightKg.toString());
  late String _gender = u.gender;
  late String _blood = u.bloodGroup;

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    u
      ..name = _name.text.trim()
      ..email = _email.text.trim()
      ..gender = _gender
      ..bloodGroup = _blood
      ..heightCm = double.parse(_height.text)
      ..weightKg = double.parse(_weight.text);
    await store.setUser(u);
    if (!mounted) return;
    showSnack(context, 'Profile updated');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Full name'),
              validator: (v) => (v ?? '').trim().length < 3 ? 'Enter your full name' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _email,
              decoration: const InputDecoration(labelText: 'Email'),
              validator: (v) =>
                  RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$').hasMatch((v ?? '').trim()) ? null : 'Enter a valid email',
            ),
            const SizedBox(height: 12),
            InputDecorator(
              decoration: const InputDecoration(labelText: 'Mobile number (cannot be changed)'),
              child: Text('+91 ${u.phone}'),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _gender,
                  decoration: const InputDecoration(labelText: 'Gender'),
                  items: ['Male', 'Female', 'Other'].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                  onChanged: (v) => setState(() => _gender = v!),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: DropdownButtonFormField<String>(
                  value: _blood,
                  decoration: const InputDecoration(labelText: 'Blood group'),
                  items: ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-']
                      .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                      .toList(),
                  onChanged: (v) => setState(() => _blood = v!),
                ),
              ),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _height,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'Height', suffixText: 'cm'),
                  validator: (v) {
                    final n = double.tryParse(v ?? '');
                    return n == null || n < 100 || n > 250 ? '100–250 cm' : null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _weight,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Weight', suffixText: 'kg'),
                  validator: (v) {
                    final n = double.tryParse(v ?? '');
                    return n == null || n < 20 || n > 300 ? '20–300 kg' : null;
                  },
                ),
              ),
            ]),
            if (u.isCorporate) ...[
              const SizedBox(height: 12),
              InputDecorator(
                decoration: const InputDecoration(labelText: 'Employer'),
                child: Text('${u.company}\nEmployee ID: ${u.employeeId}'),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: const Text('Save changes')),
          ],
        ),
      ),
    );
  }
}

class FamilyScreen extends StatelessWidget {
  const FamilyScreen({super.key});

  Future<void> _add(BuildContext context) async {
    final name = TextEditingController();
    final age = TextEditingController();
    String relation = 'Spouse';
    String gender = 'Female';
    final form = GlobalKey<FormState>();
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(c).viewInsets.bottom + 20),
        child: StatefulBuilder(
          builder: (c, setS) => Form(
            key: form,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Add family member', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              TextFormField(
                controller: name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Full name'),
                validator: (v) => (v ?? '').trim().length < 2 ? 'Enter a name' : null,
              ),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: relation,
                    decoration: const InputDecoration(labelText: 'Relation'),
                    items: ['Spouse', 'Son', 'Daughter', 'Father', 'Mother']
                        .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                        .toList(),
                    onChanged: (v) => setS(() => relation = v!),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: age,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(labelText: 'Age'),
                    validator: (v) {
                      final n = int.tryParse(v ?? '');
                      return n == null || n > 110 ? 'Invalid' : null;
                    },
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: gender,
                decoration: const InputDecoration(labelText: 'Gender'),
                items: ['Female', 'Male', 'Other'].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                onChanged: (v) => setS(() => gender = v!),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  if (!form.currentState!.validate()) return;
                  store.addFamily(FamilyMember(
                    id: newId('FM'),
                    name: name.text.trim(),
                    relation: relation,
                    age: int.parse(age.text),
                    gender: gender,
                  ));
                  Navigator.pop(c);
                },
                child: const Text('Add member'),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Family members')),
        floatingActionButton: store.family.length >= 6
            ? null
            : FloatingActionButton.extended(
                onPressed: () => _add(context), icon: const Icon(Icons.person_add_alt), label: const Text('Add member')),
        body: store.family.isEmpty
            ? EmptyState(
                icon: Icons.family_restroom,
                title: 'No family members',
                message: 'Add dependants covered under your policy to book services and file claims for them.',
                actionLabel: 'Add member',
                onAction: () => _add(context),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: store.family.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final f = store.family[i];
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primary.withOpacity(0.12),
                        child: Text(f.name[0].toUpperCase(), style: const TextStyle(color: AppColors.primary)),
                      ),
                      title: Text(f.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text('${f.relation} • ${f.age} yrs • ${f.gender}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                        onPressed: () async {
                          if (await confirmDialog(context, 'Remove ${f.name}?', 'They will no longer appear as a patient.',
                              confirm: 'Remove', danger: true)) {
                            store.removeFamily(f.id);
                          }
                        },
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('Help & support')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Column(children: [
                ListTile(
                  leading: const IconBadge(Icons.call_outlined, AppColors.success),
                  title: const Text('Call customer care'),
                  subtitle: const Text('1800-000-0000 • 8 AM – 8 PM, all days'),
                  onTap: () {
                    Clipboard.setData(const ClipboardData(text: '18000000000'));
                    showSnack(context, 'Number copied');
                  },
                ),
                const Divider(height: 1, indent: 72),
                ListTile(
                  leading: const IconBadge(Icons.email_outlined, AppColors.steps),
                  title: const Text('Email us'),
                  subtitle: const Text('support@healthapp.example'),
                  onTap: () {
                    Clipboard.setData(const ClipboardData(text: 'support@healthapp.example'));
                    showSnack(context, 'Email copied');
                  },
                ),
                const Divider(height: 1, indent: 72),
                ListTile(
                  leading: const IconBadge(Icons.confirmation_number_outlined, AppColors.accent),
                  title: const Text('Raise a support ticket'),
                  subtitle: const Text('We usually respond within 24 hours'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => push(context, const NewTicketScreen()),
                ),
              ]),
            ),
            if (store.tickets.isNotEmpty) ...[
              const SectionTitle('My tickets'),
              ...store.tickets.map((t) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        title: Text(t.subject, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text('${t.id} • ${t.category} • ${fmtDate.format(t.createdAt)}'),
                        trailing: StatusChip(t.status),
                      ),
                    ),
                  )),
            ],
            const SectionTitle('Frequently asked questions'),
            Card(
              child: Column(
                children: faqs
                    .map((f) => ExpansionTile(
                          shape: const Border(),
                          title: Text(f[0], style: const TextStyle(fontWeight: FontWeight.w600)),
                          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          children: [Text(f[1], style: const TextStyle(color: AppColors.muted, height: 1.4))],
                        ))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NewTicketScreen extends StatefulWidget {
  const NewTicketScreen({super.key});
  @override
  State<NewTicketScreen> createState() => _NewTicketScreenState();
}

class _NewTicketScreenState extends State<NewTicketScreen> {
  final _form = GlobalKey<FormState>();
  final _subject = TextEditingController();
  final _msg = TextEditingController();
  String _cat = 'Appointments';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New ticket')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              value: _cat,
              decoration: const InputDecoration(labelText: 'Category'),
              items: ['Appointments', 'Lab tests', 'Pharmacy orders', 'Claims', 'Bank details', 'Registration / login', 'Other']
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _cat = v!),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _subject,
              decoration: const InputDecoration(labelText: 'Subject'),
              validator: (v) => (v ?? '').trim().length < 5 ? 'Please add a short subject' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _msg,
              maxLines: 6,
              decoration: const InputDecoration(labelText: 'Describe the issue', alignLabelWithHint: true),
              validator: (v) => (v ?? '').trim().length < 15 ? 'Please describe the issue (min 15 characters)' : null,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: () async {
                if (!_form.currentState!.validate()) return;
                await store.addTicket(SupportTicket(
                  id: newId('TKT'),
                  subject: _subject.text.trim(),
                  category: _cat,
                  message: _msg.text.trim(),
                  createdAt: DateTime.now(),
                ));
                if (!context.mounted) return;
                showSnack(context, 'Ticket raised. Our team will contact you soon.');
                Navigator.pop(context);
              },
              child: const Text('Submit ticket'),
            ),
          ],
        ),
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: const Padding(
        padding: EdgeInsets.all(24),
        child: Column(children: [
          SizedBox(height: 20),
          AppLogo(size: 88),
          SizedBox(height: 16),
          Text('HealthApp', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          Text('Version 1.0.0', style: TextStyle(color: AppColors.muted)),
          SizedBox(height: 24),
          Text(
            'HealthApp is an all-in-one wellness companion for employees and individuals: book doctor consultations, '
            'lab tests, medicines and health checkups, manage insurance claims, and build healthy habits with '
            'step, sleep and water tracking and preventive programs.',
            textAlign: TextAlign.center,
            style: TextStyle(height: 1.5),
          ),
          SizedBox(height: 16),
          Text('All data in this version is stored only on your device.',
              textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
          Spacer(),
          Text('Icons: Material Icons (Apache License 2.0)', style: TextStyle(color: AppColors.muted, fontSize: 12)),
        ]),
      ),
    );
  }
}
