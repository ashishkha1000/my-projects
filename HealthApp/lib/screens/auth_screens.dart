import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/catalog.dart';
import '../data/models.dart';
import '../data/store.dart';
import '../main.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(PageRouteBuilder(
        pageBuilder: (_, __, ___) => const RootGate(),
        transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
      ));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppLogo(size: 96),
            const SizedBox(height: 18),
            const Text('HealthApp',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.text)),
            const SizedBox(height: 6),
            Text('Your wellness, all in one place', style: TextStyle(color: AppColors.muted.withOpacity(0.9))),
          ],
        ),
      ),
    );
  }
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pc = PageController();
  int _page = 0;

  static const _pages = [
    (Icons.medical_services_outlined, 'Care when you need it',
        'Consult doctors by video or in-clinic, book lab tests at home and order medicines — in a few taps.'),
    (Icons.shield_outlined, 'Insurance made simple',
        'View your policy, submit reimbursement claims and track every step until the money reaches your bank.'),
    (Icons.directions_walk_rounded, 'Build healthy habits',
        'Track steps, sleep and water, and join preventive programs designed to lower lifestyle risks.'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(onPressed: store.setOnboarded, child: const Text('Skip')),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pc,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) {
                  final p = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.08),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(p.$1, size: 96, color: AppColors.primary),
                        ),
                        const SizedBox(height: 40),
                        Text(p.$2,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        Text(p.$3,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: AppColors.muted, fontSize: 15, height: 1.4)),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _pages.length,
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.all(4),
                  width: i == _page ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == _page ? AppColors.primary : AppColors.primary.withOpacity(0.25),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: FilledButton(
                onPressed: () {
                  if (_page < _pages.length - 1) {
                    _pc.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
                  } else {
                    store.setOnboarded();
                  }
                },
                child: Text(_page < _pages.length - 1 ? 'Next' : 'Get started'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String? validatePhone(String? v) {
  final s = (v ?? '').trim();
  if (!RegExp(r'^[6-9]\d{9}$').hasMatch(s)) return 'Enter a valid 10-digit mobile number';
  return null;
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _phone = TextEditingController();

  Future<void> _continue() async {
    if (!_form.currentState!.validate()) return;
    final phone = _phone.text.trim();
    if (!store.accountExists(phone)) {
      final go = await confirmDialog(context, 'New here?',
          'No account found for +91 $phone. Would you like to create one?',
          confirm: 'Register');
      if (go && mounted) push(context, RegisterScreen(phone: phone));
      return;
    }
    if (!mounted) return;
    final ok = await push<bool>(context, OtpScreen(phone: phone));
    if (ok == true) await store.login(phone);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 40),
                const AppLogo(size: 64),
                const SizedBox(height: 28),
                const Text('Welcome to HealthApp',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                const Text('Log in with your mobile number to continue.',
                    style: TextStyle(color: AppColors.muted)),
                const SizedBox(height: 32),
                TextFormField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  maxLength: 10,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                    labelText: 'Mobile number',
                    prefixText: '+91  ',
                    counterText: '',
                    prefixIcon: Icon(Icons.phone_android),
                  ),
                  validator: validatePhone,
                ),
                const SizedBox(height: 24),
                FilledButton(onPressed: _continue, child: const Text('Get OTP')),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('New to HealthApp?'),
                    TextButton(
                      onPressed: () => push(context, RegisterScreen(phone: _phone.text.trim())),
                      child: const Text('Create account'),
                    ),
                  ],
                ),
                const SizedBox(height: 40),
                const Text(
                  'By continuing you agree to the Terms of Use and Privacy Policy. Your data stays on this device.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// OTP is simulated locally: the generated code is shown in a banner since
/// there is no SMS backend in this build.
class OtpScreen extends StatefulWidget {
  final String phone;
  const OtpScreen({super.key, required this.phone});
  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  late String _code;
  final _ctrl = TextEditingController();
  String? _error;
  int _seconds = 30;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _send();
  }

  void _send() {
    _code = (1000 + Random().nextInt(9000)).toString();
    _seconds = 30;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _seconds > 0 ? _seconds-- : t.cancel());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) showSnack(context, 'Demo OTP: $_code');
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _verify() {
    if (_ctrl.text.trim() == _code) {
      Navigator.pop(context, true);
    } else {
      setState(() => _error = 'Incorrect OTP. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.white),
      backgroundColor: Colors.white,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Verify your number', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text('Enter the 4-digit code sent to +91 ${widget.phone}',
                style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: AppColors.warning.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
              child: Row(children: [
                const Icon(Icons.info_outline, size: 18, color: AppColors.warning),
                const SizedBox(width: 8),
                Expanded(child: Text('Demo mode — your OTP is $_code')),
              ]),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _ctrl,
              keyboardType: TextInputType.number,
              maxLength: 4,
              autofocus: true,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 28, letterSpacing: 18, fontWeight: FontWeight.w700),
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(counterText: '', errorText: _error),
              onChanged: (v) {
                if (v.length == 4) _verify();
              },
            ),
            const SizedBox(height: 16),
            Center(
              child: _seconds > 0
                  ? Text('Resend code in ${_seconds}s', style: const TextStyle(color: AppColors.muted))
                  : TextButton(onPressed: () => setState(_send), child: const Text('Resend OTP')),
            ),
            const Spacer(),
            FilledButton(onPressed: _verify, child: const Text('Verify & continue')),
          ],
        ),
      ),
    );
  }
}

class RegisterScreen extends StatefulWidget {
  final String phone;
  const RegisterScreen({super.key, this.phone = ''});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  late final _phone = TextEditingController(text: widget.phone);
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _empId = TextEditingController();
  bool _corporate = true;
  String? _company;
  String _gender = 'Male';
  DateTime? _dob;
  bool _agree = false;
  bool _busy = false;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_dob == null) {
      showSnack(context, 'Please select your date of birth', error: true);
      return;
    }
    if (!_agree) {
      showSnack(context, 'Please accept the terms to continue', error: true);
      return;
    }
    final phone = _phone.text.trim();
    if (store.accountExists(phone)) {
      showSnack(context, 'An account with this number already exists. Please log in.', error: true);
      return;
    }
    final ok = await push<bool>(context, OtpScreen(phone: phone));
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    await store.register(UserProfile(
      name: _name.text.trim(),
      email: _email.text.trim(),
      phone: phone,
      isCorporate: _corporate,
      company: _corporate ? _company! : '',
      employeeId: _corporate ? _empId.text.trim().toUpperCase() : '',
      gender: _gender,
      dob: _dob,
    ));
    if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Corporate'), icon: Icon(Icons.business)),
                ButtonSegment(value: false, label: Text('Individual'), icon: Icon(Icons.person)),
              ],
              selected: {_corporate},
              onSelectionChanged: (s) => setState(() => _corporate = s.first),
            ),
            const SizedBox(height: 20),
            if (_corporate) ...[
              DropdownButtonFormField<String>(
                value: _company,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Company', prefixIcon: Icon(Icons.apartment)),
                items: companies.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                onChanged: (v) => setState(() => _company = v),
                validator: (v) => v == null ? 'Select your company' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _empId,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'Employee ID', prefixIcon: Icon(Icons.badge_outlined)),
                validator: (v) => RegExp(r'^[A-Za-z0-9-]{3,15}$').hasMatch((v ?? '').trim())
                    ? null
                    : 'Use 3–15 letters, numbers or hyphens',
              ),
              const SizedBox(height: 14),
            ],
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline)),
              validator: (v) => (v ?? '').trim().length < 3 ? 'Enter your full name' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                  labelText: 'Mobile number', prefixText: '+91  ', counterText: '', prefixIcon: Icon(Icons.phone_android)),
              validator: validatePhone,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                  labelText: _corporate ? 'Work email' : 'Email', prefixIcon: const Icon(Icons.email_outlined)),
              validator: (v) => RegExp(r'^[\w.+-]+@[\w-]+\.[\w.-]+$').hasMatch((v ?? '').trim())
                  ? null
                  : 'Enter a valid email address',
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _gender,
                    decoration: const InputDecoration(labelText: 'Gender'),
                    items: ['Male', 'Female', 'Other']
                        .map((g) => DropdownMenuItem(value: g, child: Text(g)))
                        .toList(),
                    onChanged: (v) => setState(() => _gender = v!),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () async {
                      final d = await showDatePicker(
                        context: context,
                        initialDate: _dob ?? DateTime(1995),
                        firstDate: DateTime(1930),
                        lastDate: DateTime.now().subtract(const Duration(days: 365 * 18)),
                      );
                      if (d != null) setState(() => _dob = d);
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(labelText: 'Date of birth'),
                      child: Text(_dob == null ? 'Select' : fmtDate.format(_dob!)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            CheckboxListTile(
              value: _agree,
              onChanged: (v) => setState(() => _agree = v ?? false),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('I agree to the Terms of Use and Privacy Policy', style: TextStyle(fontSize: 14)),
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: _busy ? null : _submit,
              child: _busy
                  ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Register'),
            ),
          ],
        ),
      ),
    );
  }
}
