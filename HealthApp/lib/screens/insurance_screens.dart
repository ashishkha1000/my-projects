import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/catalog.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';

String policyNumber() {
  final u = store.user!;
  final seed = (u.phone.hashCode.abs() % 900000 + 100000).toString();
  return 'HA/GMC/2026/$seed';
}

class InsuranceTab extends StatelessWidget {
  const InsuranceTab({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final u = store.user!;
        final used = store.claimedAmount;
        const total = AppStore.sumInsured;
        return Scaffold(
          appBar: AppBar(title: const Text('Insurance')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              PolicyCard(onTap: () => push(context, const ECardScreen())),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Sum insured utilisation', style: TextStyle(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: used / total,
                          minHeight: 10,
                          backgroundColor: AppColors.primary.withOpacity(0.12),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(children: [
                        Text('Used ${money.format(used)}', style: const TextStyle(color: AppColors.muted)),
                        const Spacer(),
                        Text('Balance ${money.format(total - used)}',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                      ]),
                    ],
                  ),
                ),
              ),
              const SectionTitle('Quick actions'),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.05,
                children: [
                  _Action(Icons.note_add_outlined, 'Submit claim', () => push(context, const SubmitClaimScreen())),
                  _Action(Icons.track_changes_outlined, 'Track claims', () => push(context, const ClaimsListScreen())),
                  _Action(Icons.badge_outlined, 'E-card', () => push(context, const ECardScreen())),
                  _Action(Icons.local_hospital_outlined, 'Network hospitals',
                      () => push(context, const NetworkHospitalsScreen())),
                  _Action(Icons.account_balance_outlined, 'Bank details',
                      () => push(context, const BankDetailsScreen())),
                  _Action(Icons.description_outlined, 'Policy benefits', () => push(context, const BenefitsScreen())),
                ],
              ),
              SectionTitle('Recent claims',
                  action: store.claims.isEmpty ? null : 'View all',
                  onAction: () => push(context, const ClaimsListScreen())),
              if (store.claims.isEmpty)
                Card(
                  child: ListTile(
                    leading: const IconBadge(Icons.receipt_long_outlined, AppColors.primary),
                    title: const Text('No claims yet'),
                    subtitle: Text(u.isCorporate
                        ? 'OPD bills, pharmacy and hospital expenses can be claimed here.'
                        : 'Submit a reimbursement claim in a few steps.'),
                  ),
                )
              else
                ...store.claims.take(3).map((c) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: ClaimTile(claim: c),
                    )),
            ],
          ),
        );
      },
    );
  }
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Action(this.icon, this.label, this.onTap);
  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconBadge(icon, AppColors.primary),
              const SizedBox(height: 8),
              Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ),
    );
  }
}

class PolicyCard extends StatelessWidget {
  final VoidCallback? onTap;
  const PolicyCard({super.key, this.onTap});
  @override
  Widget build(BuildContext context) {
    final u = store.user!;
    final now = DateTime.now();
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
              colors: [Color(0xFF1F4E79), Color(0xFF0B8A7A)], begin: Alignment.topLeft, end: Alignment.bottomRight),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.shield, color: Colors.white),
              const SizedBox(width: 8),
              Text(u.isCorporate ? 'Group Mediclaim' : 'Family Health Cover',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(8)),
                child: const Text('ACTIVE', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
              ),
            ]),
            const SizedBox(height: 18),
            Text(money.format(AppStore.sumInsured),
                style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800)),
            const Text('Sum insured (family floater)', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: _kv('Policy no.', policyNumber())),
              _kv('Valid till', fmtDate.format(DateTime(now.year, 12, 31))),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _kv('Primary member', u.name)),
              _kv('Members', '${1 + store.family.length}'),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _kv(String k, String v) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(k, style: const TextStyle(color: Colors.white60, fontSize: 11)),
        Text(v, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
      ]);
}

class ECardScreen extends StatelessWidget {
  const ECardScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final u = store.user!;
    final members = ['${u.name} (Self)', ...store.family.map((f) => '${f.name} (${f.relation}, ${f.age})')];
    return Scaffold(
      appBar: AppBar(title: const Text('Health E-card')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const PolicyCard(),
          const SectionTitle('Covered members'),
          Card(
            child: Column(
              children: members
                  .asMap()
                  .entries
                  .map((e) => ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppColors.primary.withOpacity(0.12),
                          child: Text('${e.key + 1}', style: const TextStyle(color: AppColors.primary)),
                        ),
                        title: Text(e.value),
                        subtitle: Text('Member ID: ${policyNumber().split('/').last}-${(e.key + 1).toString().padLeft(2, '0')}'),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Show this e-card at the hospital insurance desk for cashless treatment at network hospitals.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: policyNumber()));
              showSnack(context, 'Policy number copied');
            },
            icon: const Icon(Icons.copy),
            label: const Text('Copy policy number'),
          ),
        ],
      ),
    );
  }
}

class BenefitsScreen extends StatelessWidget {
  const BenefitsScreen({super.key});
  @override
  Widget build(BuildContext context) {
    const rows = [
      ['Hospitalisation', 'Up to sum insured'],
      ['Pre & post hospitalisation', '30 / 60 days'],
      ['Room rent', '1% of SI per day'],
      ['ICU charges', '2% of SI per day'],
      ['Day-care procedures', 'Covered'],
      ['Maternity', '₹50,000 (normal) / ₹75,000 (C-section)'],
      ['OPD reimbursement', '₹25,000 per year'],
      ['Ambulance', '₹2,000 per event'],
      ['Annual health checkup', '1 per member per year'],
      ['Pre-existing diseases', 'Covered from day 1'],
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Policy benefits')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(children: rows.map((r) => InfoRow(r[0], r[1])).toList()),
            ),
          ),
          const SectionTitle('Not covered'),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                '• Cosmetic and aesthetic treatments\n• Self-inflicted injuries\n• Experimental treatments\n• Non-medical consumables beyond policy limits',
                style: TextStyle(height: 1.6),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ClaimTile extends StatelessWidget {
  final Claim claim;
  const ClaimTile({super.key, required this.claim});
  @override
  Widget build(BuildContext context) {
    final c = claim;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        onTap: () => push(context, ClaimDetailScreen(id: c.id)),
        leading: const IconBadge(Icons.receipt_long_outlined, AppColors.primary),
        title: Text('${c.type} • ${money.format(c.amount)}', style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('${c.id}\n${c.patient} • ${fmtDate.format(c.submittedOn)}'),
        isThreeLine: true,
        trailing: StatusChip(c.status),
      ),
    );
  }
}

class ClaimsListScreen extends StatelessWidget {
  const ClaimsListScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('My Claims')),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => push(context, const SubmitClaimScreen()),
          icon: const Icon(Icons.add),
          label: const Text('New claim'),
        ),
        body: store.claims.isEmpty
            ? EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No claims submitted',
                message: 'Submit OPD or hospitalisation bills for reimbursement and track them here.',
                actionLabel: 'Submit a claim',
                onAction: () => push(context, const SubmitClaimScreen()),
              )
            : RefreshIndicator(
                onRefresh: () async => store.refresh(),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                  itemCount: store.claims.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) => ClaimTile(claim: store.claims[i]),
                ),
              ),
      ),
    );
  }
}

class ClaimDetailScreen extends StatelessWidget {
  final String id;
  const ClaimDetailScreen({super.key, required this.id});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final c = store.claims.firstWhere((x) => x.id == id);
        return Scaffold(
          appBar: AppBar(title: Text(c.id)),
          body: RefreshIndicator(
            onRefresh: () async => store.refresh(),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(children: [
                      Row(children: [
                        Expanded(
                            child: Text(money.format(c.amount),
                                style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800))),
                        StatusChip(c.status),
                      ]),
                      const Divider(height: 24),
                      InfoRow('Claim type', c.type),
                      InfoRow('Patient', c.patient),
                      InfoRow('Hospital / clinic', c.hospital),
                      InfoRow('Treatment date', fmtDate.format(c.treatmentDate)),
                      InfoRow('Submitted on', fmtDateTime.format(c.submittedOn)),
                      if (c.approvedAmount > 0) InfoRow('Approved amount', money.format(c.approvedAmount), bold: true),
                      if (store.bank != null) InfoRow('Payout to', '${store.bank!.bankName} ${store.bank!.masked}'),
                    ]),
                  ),
                ),
                const SectionTitle('Claim status'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: List.generate(c.stages.length, (i) {
                        final s = c.stages[i];
                        final done = s.at != null;
                        final last = i == c.stages.length - 1;
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Column(children: [
                                Icon(done ? Icons.check_circle : Icons.radio_button_unchecked,
                                    color: done ? AppColors.success : AppColors.muted.withOpacity(0.5)),
                                if (!last)
                                  Expanded(
                                    child: Container(
                                      width: 2,
                                      color: done && c.stages[i + 1].at != null
                                          ? AppColors.success
                                          : AppColors.muted.withOpacity(0.25),
                                    ),
                                  ),
                              ]),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 18),
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Text(s.label,
                                        style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: done ? AppColors.text : AppColors.muted)),
                                    Text(done ? fmtDateTime.format(s.at!) : 'Pending',
                                        style: const TextStyle(color: AppColors.muted, fontSize: 12)),
                                  ]),
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ),
                  ),
                ),
                const SectionTitle('Documents submitted'),
                Card(
                  child: Column(
                    children: c.documents
                        .map((d) => ListTile(
                              dense: true,
                              leading: const Icon(Icons.insert_drive_file_outlined, color: AppColors.primary),
                              title: Text(d),
                            ))
                        .toList(),
                  ),
                ),
                if (c.description.isNotEmpty) ...[
                  const SectionTitle('Description'),
                  Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(c.description))),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class SubmitClaimScreen extends StatefulWidget {
  const SubmitClaimScreen({super.key});
  @override
  State<SubmitClaimScreen> createState() => _SubmitClaimScreenState();
}

class _SubmitClaimScreenState extends State<SubmitClaimScreen> {
  final _form = GlobalKey<FormState>();
  String _type = 'OPD Reimbursement';
  late String _patient = store.patients.first;
  final _hospital = TextEditingController();
  final _amount = TextEditingController();
  final _desc = TextEditingController();
  DateTime? _date;
  final Set<String> _docs = {};
  bool _busy = false;

  static const _types = ['OPD Reimbursement', 'Hospitalisation Reimbursement', 'Pharmacy Reimbursement'];
  static const _allDocs = [
    'Original bills / invoices',
    'Doctor prescription',
    'Payment receipts',
    'Diagnostic reports',
    'Discharge summary',
    'Cancelled cheque',
  ];

  Future<void> _submit() async {
    if (store.bank == null) {
      final go = await confirmDialog(context, 'Bank details needed',
          'Add your bank account first so the approved amount can be credited to you.',
          confirm: 'Add now');
      if (go && mounted) push(context, const BankDetailsScreen());
      return;
    }
    if (!_form.currentState!.validate()) return;
    if (_date == null) {
      showSnack(context, 'Select the treatment date', error: true);
      return;
    }
    if (!_docs.contains('Original bills / invoices')) {
      showSnack(context, 'Bills / invoices are mandatory for reimbursement', error: true);
      return;
    }
    setState(() => _busy = true);
    final c = await store.submitClaim(
      type: _type,
      patient: _patient,
      hospital: _hospital.text.trim(),
      treatmentDate: _date!,
      amount: double.parse(_amount.text.trim()),
      description: _desc.text.trim(),
      documents: _docs.toList(),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    push(
        context,
        SuccessScreen(
          title: 'Claim submitted',
          message: 'You can track the status of your claim under Insurance → Track claims.',
          details: [
            InfoRow('Claim ID', c.id),
            InfoRow('Patient', c.patient),
            InfoRow('Amount', money.format(c.amount), bold: true),
            InfoRow('Payout to', '${store.bank!.bankName} ${store.bank!.masked}'),
          ],
        ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Submit claim')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) => Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (store.bank == null)
                Card(
                  color: const Color(0xFFFFF4E5),
                  child: ListTile(
                    leading: const Icon(Icons.account_balance_outlined, color: AppColors.warning),
                    title: const Text('Add bank details', style: TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: const Text('Required to receive your reimbursement.'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => push(context, const BankDetailsScreen()),
                  ),
                ),
              const SectionTitle('Claim details'),
              DropdownButtonFormField<String>(
                value: _type,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Claim type'),
                items: _types.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                onChanged: (v) => setState(() => _type = v!),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _patient,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Patient'),
                items: store.patients.map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                onChanged: (v) => setState(() => _patient = v!),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _hospital,
                decoration: const InputDecoration(labelText: 'Hospital / clinic / pharmacy name'),
                validator: (v) => (v ?? '').trim().length < 3 ? 'Enter the provider name' : null,
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: () async {
                  final now = DateTime.now();
                  final d = await showDatePicker(
                    context: context,
                    initialDate: _date ?? now,
                    firstDate: now.subtract(const Duration(days: 90)),
                    lastDate: now,
                    helpText: 'Claims can be filed within 90 days of treatment',
                  );
                  if (d != null) setState(() => _date = d);
                },
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Treatment date', suffixIcon: Icon(Icons.calendar_today)),
                  child: Text(_date == null ? 'Select date' : fmtDate.format(_date!)),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _amount,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}'))],
                decoration: const InputDecoration(labelText: 'Claim amount', prefixText: '₹ '),
                validator: (v) {
                  final a = double.tryParse((v ?? '').trim());
                  if (a == null || a <= 0) return 'Enter a valid amount';
                  if (_type == 'OPD Reimbursement' && a > AppStore.opdLimit) {
                    return 'OPD claims are limited to ${money.format(AppStore.opdLimit)} per year';
                  }
                  if (a > AppStore.sumInsured - store.claimedAmount) return 'Amount exceeds available balance';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _desc,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Diagnosis / description (optional)'),
              ),
              const SectionTitle('Documents you have'),
              Card(
                child: Column(
                  children: _allDocs
                      .map((d) => CheckboxListTile(
                            dense: true,
                            value: _docs.contains(d),
                            title: Text(d + (d == 'Original bills / invoices' ? ' *' : '')),
                            onChanged: (v) => setState(() => v == true ? _docs.add(d) : _docs.remove(d)),
                          ))
                      .toList(),
                ),
              ),
              const SizedBox(height: 6),
              const Text('Keep the original documents safe; they may be requested during verification.',
                  style: TextStyle(color: AppColors.muted, fontSize: 12)),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Submit claim'),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class BankDetailsScreen extends StatefulWidget {
  const BankDetailsScreen({super.key});
  @override
  State<BankDetailsScreen> createState() => _BankDetailsScreenState();
}

class _BankDetailsScreenState extends State<BankDetailsScreen> {
  final _form = GlobalKey<FormState>();
  late final _holder = TextEditingController(text: store.bank?.holder ?? store.user!.name);
  late final _acc = TextEditingController(text: store.bank?.accountNumber ?? '');
  late final _acc2 = TextEditingController(text: store.bank?.accountNumber ?? '');
  late final _ifsc = TextEditingController(text: store.bank?.ifsc ?? '');
  late final _bank = TextEditingController(text: store.bank?.bankName ?? '');

  static const _ifscBanks = {
    'SBIN': 'State Bank of India',
    'HDFC': 'HDFC Bank',
    'ICIC': 'ICICI Bank',
    'UTIB': 'Axis Bank',
    'KKBK': 'Kotak Mahindra Bank',
    'PUNB': 'Punjab National Bank',
    'BARB': 'Bank of Baroda',
    'CNRB': 'Canara Bank',
    'UBIN': 'Union Bank of India',
    'IDIB': 'Indian Bank',
    'YESB': 'Yes Bank',
    'INDB': 'IndusInd Bank',
    'FDRL': 'Federal Bank',
    'IDFB': 'IDFC First Bank',
  };

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await store.setBank(BankDetails(
      holder: _holder.text.trim(),
      accountNumber: _acc.text.trim(),
      ifsc: _ifsc.text.trim().toUpperCase(),
      bankName: _bank.text.trim(),
    ));
    if (!mounted) return;
    showSnack(context, 'Bank details saved');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bank details')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: AppColors.primary.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
              child: const Row(children: [
                Icon(Icons.lock_outline, color: AppColors.primary),
                SizedBox(width: 10),
                Expanded(child: Text('Approved claim amounts are credited to this account. Details are stored only on this device.')),
              ]),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _holder,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Account holder name'),
              validator: (v) => (v ?? '').trim().length < 3 ? 'Enter the name as per bank records' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _acc,
              keyboardType: TextInputType.number,
              obscureText: true,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Account number'),
              validator: (v) => RegExp(r'^\d{9,18}$').hasMatch((v ?? '').trim()) ? null : 'Account number must be 9–18 digits',
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _acc2,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Re-enter account number'),
              validator: (v) => (v ?? '').trim() == _acc.text.trim() ? null : 'Account numbers do not match',
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _ifsc,
              textCapitalization: TextCapitalization.characters,
              maxLength: 11,
              decoration: const InputDecoration(labelText: 'IFSC code', counterText: '', hintText: 'e.g. HDFC0001234'),
              onChanged: (v) {
                final code = v.toUpperCase();
                if (code.length >= 4 && _ifscBanks.containsKey(code.substring(0, 4)) && _bank.text.isEmpty) {
                  _bank.text = _ifscBanks[code.substring(0, 4)]!;
                }
              },
              validator: (v) => RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$').hasMatch((v ?? '').trim().toUpperCase())
                  ? null
                  : 'Enter a valid 11-character IFSC (e.g. HDFC0001234)',
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _bank,
              decoration: const InputDecoration(labelText: 'Bank name'),
              validator: (v) => (v ?? '').trim().length < 3 ? 'Enter the bank name' : null,
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: const Text('Save bank details')),
          ],
        ),
      ),
    );
  }
}

class NetworkHospitalsScreen extends StatefulWidget {
  const NetworkHospitalsScreen({super.key});
  @override
  State<NetworkHospitalsScreen> createState() => _NetworkHospitalsScreenState();
}

class _NetworkHospitalsScreenState extends State<NetworkHospitalsScreen> {
  String _q = '';
  String _city = 'All';
  @override
  Widget build(BuildContext context) {
    final cities = ['All', ...{...networkHospitals.map((h) => h.city)}];
    final list = networkHospitals
        .where((h) =>
            (_city == 'All' || h.city == _city) &&
            (h.name.toLowerCase().contains(_q.toLowerCase()) || h.address.toLowerCase().contains(_q.toLowerCase())))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Network hospitals')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            decoration: const InputDecoration(hintText: 'Search hospital or area', prefixIcon: Icon(Icons.search)),
            onChanged: (v) => setState(() => _q = v),
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: cities
                .map((c) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(label: Text(c), selected: _city == c, onSelected: (_) => setState(() => _city = c)),
                    ))
                .toList(),
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const EmptyState(icon: Icons.local_hospital_outlined, title: 'No hospitals found', message: 'Try another city or search.')
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (_, i) {
                    final h = list[i];
                    return Card(
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        leading: const IconBadge(Icons.local_hospital_outlined, AppColors.danger),
                        title: Text(h.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${h.address}, ${h.city}\n${h.type}'),
                        isThreeLine: true,
                        trailing: StatusChip(h.cashless ? 'Cashless' : 'Reimbursement'),
                      ),
                    );
                  },
                ),
        ),
      ]),
    );
  }
}
