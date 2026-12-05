import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Single app-wide state holder, persisted to SharedPreferences.
class AppStore extends ChangeNotifier {
  late SharedPreferences _prefs;

  bool onboarded = false;
  UserProfile? user;
  List<FamilyMember> family = [];
  List<Appointment> appointments = [];
  List<PharmacyOrder> orders = [];
  List<Claim> claims = [];
  BankDetails? bank;
  List<SleepLog> sleepLogs = [];
  DateTime? sleepStartedAt; // "sleep mode" running
  Map<String, int> steps = {}; // day -> steps
  Map<String, int> water = {}; // day -> glasses
  int stepGoal = 8000;
  int waterGoal = 8;
  Map<String, String> enrolledPrograms = {}; // programId -> start date ISO
  Map<String, List<int>> programTasks = {}; // "programId|day" -> done indexes
  List<SupportTicket> tickets = [];
  List<CartItem> labCart = [];
  List<CartItem> pharmacyCart = [];

  // step sensor bookkeeping
  int? stepBaseline;
  String? stepBaselineDay;

  bool get loggedIn => user != null;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    onboarded = _prefs.getBool('onboarded') ?? false;
    final u = _prefs.getString('user');
    user = u != null ? UserProfile.fromJson(jsonDecode(u)) : null;
    family = _list('family', FamilyMember.fromJson);
    appointments = _list('appointments', Appointment.fromJson);
    orders = _list('orders', PharmacyOrder.fromJson);
    claims = _list('claims', Claim.fromJson);
    sleepLogs = _list('sleep', SleepLog.fromJson);
    tickets = _list('tickets', SupportTicket.fromJson);
    labCart = _list('labCart', CartItem.fromJson);
    pharmacyCart = _list('pharmacyCart', CartItem.fromJson);
    final b = _prefs.getString('bank');
    bank = b != null ? BankDetails.fromJson(jsonDecode(b)) : null;
    final s = _prefs.getString('sleepStartedAt');
    sleepStartedAt = s != null ? DateTime.parse(s) : null;
    steps = Map<String, int>.from(jsonDecode(_prefs.getString('steps') ?? '{}'));
    water = Map<String, int>.from(jsonDecode(_prefs.getString('water') ?? '{}'));
    stepGoal = _prefs.getInt('stepGoal') ?? 8000;
    waterGoal = _prefs.getInt('waterGoal') ?? 8;
    enrolledPrograms =
        Map<String, String>.from(jsonDecode(_prefs.getString('programs') ?? '{}'));
    programTasks = (jsonDecode(_prefs.getString('programTasks') ?? '{}') as Map)
        .map((k, v) => MapEntry(k as String, List<int>.from(v)));
    stepBaseline = _prefs.getInt('stepBaseline');
    stepBaselineDay = _prefs.getString('stepBaselineDay');
    _refreshStatuses();
  }

  List<T> _list<T>(String key, T Function(Map<String, dynamic>) f) {
    final raw = _prefs.getString(key);
    if (raw == null) return [];
    return (jsonDecode(raw) as List).map((e) => f(Map<String, dynamic>.from(e))).toList();
  }

  Future<void> _save(String key, Object value) async {
    await _prefs.setString(key, jsonEncode(value));
  }

  void _changed() => notifyListeners();

  /// Move past appointments to completed and progress demo claims / orders over time.
  void _refreshStatuses() {
    final now = DateTime.now();
    var dirty = false;
    for (final a in appointments) {
      if (a.status == ApptStatus.upcoming && a.dateTime.isBefore(now.subtract(const Duration(hours: 1)))) {
        a.status = ApptStatus.completed;
        dirty = true;
      }
    }
    for (final c in claims) {
      final age = now.difference(c.submittedOn);
      if (c.status == 'Submitted' && age.inMinutes >= 2) {
        c.status = 'Under review';
        c.stages[1].at = c.submittedOn.add(const Duration(minutes: 2));
        dirty = true;
      }
      if (c.status == 'Under review' && age.inMinutes >= 10) {
        c.status = 'Approved';
        c.approvedAmount = (c.amount * 0.9).roundToDouble();
        c.stages[2].at = c.submittedOn.add(const Duration(minutes: 10));
        dirty = true;
      }
      if (c.status == 'Approved' && age.inHours >= 24) {
        c.status = 'Settled';
        c.stages[3].at = c.submittedOn.add(const Duration(hours: 24));
        dirty = true;
      }
    }
    for (final o in orders) {
      final age = now.difference(o.date);
      final next = age.inHours >= 24
          ? 'Delivered'
          : age.inHours >= 4
              ? 'Shipped'
              : age.inMinutes >= 30
                  ? 'Packed'
                  : 'Placed';
      if (o.status != 'Cancelled' && o.status != next) {
        o.status = next;
        dirty = true;
      }
    }
    if (dirty) {
      _save('appointments', appointments);
      _save('claims', claims);
      _save('orders', orders);
    }
  }

  void refresh() {
    _refreshStatuses();
    _changed();
  }

  // ---------- onboarding / auth ----------
  Future<void> setOnboarded() async {
    onboarded = true;
    await _prefs.setBool('onboarded', true);
    _changed();
  }

  /// Registered accounts are stored locally keyed by phone.
  Map<String, dynamic> get _accounts =>
      Map<String, dynamic>.from(jsonDecode(_prefs.getString('accounts') ?? '{}'));

  bool accountExists(String phone) => _accounts.containsKey(phone);

  Future<void> register(UserProfile u) async {
    final acc = _accounts..[u.phone] = u.toJson();
    await _save('accounts', acc);
    await setUser(u);
  }

  Future<bool> login(String phone) async {
    final acc = _accounts;
    if (!acc.containsKey(phone)) return false;
    await setUser(UserProfile.fromJson(Map<String, dynamic>.from(acc[phone])));
    return true;
  }

  Future<void> setUser(UserProfile u) async {
    user = u;
    await _save('user', u.toJson());
    final acc = _accounts..[u.phone] = u.toJson();
    await _save('accounts', acc);
    _changed();
  }

  Future<void> logout() async {
    user = null;
    await _prefs.remove('user');
    _changed();
  }

  List<String> get patients =>
      [if (user != null) '${user!.name} (Self)', ...family.map((f) => '${f.name} (${f.relation})')];

  // ---------- family ----------
  Future<void> addFamily(FamilyMember m) async {
    family.add(m);
    await _save('family', family);
    _changed();
  }

  Future<void> removeFamily(String id) async {
    family.removeWhere((f) => f.id == id);
    await _save('family', family);
    _changed();
  }

  // ---------- appointments ----------
  Future<void> addAppointment(Appointment a) async {
    appointments.add(a);
    await _save('appointments', appointments);
    _changed();
  }

  Future<void> cancelAppointment(String id) async {
    appointments.firstWhere((a) => a.id == id).status = ApptStatus.cancelled;
    await _save('appointments', appointments);
    _changed();
  }

  Future<void> rescheduleAppointment(String id, DateTime when) async {
    appointments.firstWhere((a) => a.id == id).dateTime = when;
    await _save('appointments', appointments);
    _changed();
  }

  List<Appointment> get upcomingAppointments =>
      appointments.where((a) => a.isUpcoming).toList()..sort((a, b) => a.dateTime.compareTo(b.dateTime));

  List<Appointment> get pastAppointments =>
      appointments.where((a) => !a.isUpcoming).toList()..sort((a, b) => b.dateTime.compareTo(a.dateTime));

  // ---------- carts ----------
  void _addTo(List<CartItem> cart, CartItem item) {
    final i = cart.indexWhere((c) => c.id == item.id);
    if (i >= 0) {
      cart[i].qty += item.qty;
    } else {
      cart.add(item);
    }
  }

  Future<void> addToLabCart(CartItem item) async {
    if (labCart.any((c) => c.id == item.id)) return;
    labCart.add(item);
    await _save('labCart', labCart);
    _changed();
  }

  Future<void> removeFromLabCart(String id) async {
    labCart.removeWhere((c) => c.id == id);
    await _save('labCart', labCart);
    _changed();
  }

  Future<void> clearLabCart() async {
    labCart.clear();
    await _save('labCart', labCart);
    _changed();
  }

  int pharmacyQty(String id) {
    final i = pharmacyCart.indexWhere((c) => c.id == id);
    return i >= 0 ? pharmacyCart[i].qty : 0;
  }

  Future<void> addToPharmacyCart(CartItem item) async {
    _addTo(pharmacyCart, item);
    await _save('pharmacyCart', pharmacyCart);
    _changed();
  }

  Future<void> changePharmacyQty(String id, int delta) async {
    final i = pharmacyCart.indexWhere((c) => c.id == id);
    if (i < 0) return;
    pharmacyCart[i].qty += delta;
    if (pharmacyCart[i].qty <= 0) pharmacyCart.removeAt(i);
    await _save('pharmacyCart', pharmacyCart);
    _changed();
  }

  double get pharmacyTotal => pharmacyCart.fold(0, (s, c) => s + c.price * c.qty);
  double get labTotal => labCart.fold(0, (s, c) => s + c.price * c.qty);

  Future<PharmacyOrder> placeOrder(String address, bool rx, double total) async {
    final o = PharmacyOrder(
      id: newId('ORD'),
      items: pharmacyCart.map((c) => CartItem(id: c.id, name: c.name, price: c.price, qty: c.qty)).toList(),
      total: total,
      date: DateTime.now(),
      address: address,
      prescriptionAttached: rx,
    );
    orders.insert(0, o);
    pharmacyCart.clear();
    await _save('orders', orders);
    await _save('pharmacyCart', pharmacyCart);
    _changed();
    return o;
  }

  Future<void> cancelOrder(String id) async {
    orders.firstWhere((o) => o.id == id).status = 'Cancelled';
    await _save('orders', orders);
    _changed();
  }

  // ---------- insurance ----------
  Future<void> setBank(BankDetails b) async {
    bank = b;
    await _save('bank', b.toJson());
    _changed();
  }

  Future<Claim> submitClaim({
    required String type,
    required String patient,
    required String hospital,
    required DateTime treatmentDate,
    required double amount,
    required String description,
    required List<String> documents,
  }) async {
    final now = DateTime.now();
    final c = Claim(
      id: newId('CLM'),
      type: type,
      patient: patient,
      hospital: hospital,
      treatmentDate: treatmentDate,
      amount: amount,
      description: description,
      documents: documents,
      status: 'Submitted',
      submittedOn: now,
      stages: [
        ClaimStage('Submitted', now),
        ClaimStage('Under review', null),
        ClaimStage('Approved', null),
        ClaimStage('Settled to bank', null),
      ],
    );
    claims.insert(0, c);
    await _save('claims', claims);
    _changed();
    return c;
  }

  static const sumInsured = 500000.0;
  static const opdLimit = 25000.0;
  double get claimedAmount => claims
      .where((c) => c.status == 'Approved' || c.status == 'Settled')
      .fold(0, (s, c) => s + c.approvedAmount);

  // ---------- steps ----------
  int get todaySteps => steps[dayKey(DateTime.now())] ?? 0;

  /// Called with the cumulative hardware step counter (since device boot).
  Future<void> onSensorSteps(int cumulative) async {
    final today = dayKey(DateTime.now());
    if (stepBaselineDay != today || stepBaseline == null) {
      // New day (or first reading): keep any steps already counted today.
      stepBaseline = cumulative - (steps[today] ?? 0);
      stepBaselineDay = today;
    } else if (cumulative < stepBaseline!) {
      // Device rebooted; counter restarted from 0.
      stepBaseline = cumulative - (steps[today] ?? 0);
    }
    steps[today] = cumulative - stepBaseline!;
    await _prefs.setInt('stepBaseline', stepBaseline!);
    await _prefs.setString('stepBaselineDay', today);
    await _save('steps', steps);
    _changed();
  }

  Future<void> addManualSteps(int n) async {
    final today = dayKey(DateTime.now());
    steps[today] = (steps[today] ?? 0) + n;
    if (stepBaseline != null) stepBaseline = stepBaseline! - n;
    if (stepBaseline != null) await _prefs.setInt('stepBaseline', stepBaseline!);
    await _save('steps', steps);
    _changed();
  }

  Future<void> setStepGoal(int g) async {
    stepGoal = g;
    await _prefs.setInt('stepGoal', g);
    _changed();
  }

  List<MapEntry<DateTime, int>> lastDaysSteps(int n) {
    final now = DateTime.now();
    return List.generate(n, (i) {
      final d = DateTime(now.year, now.month, now.day).subtract(Duration(days: n - 1 - i));
      return MapEntry(d, steps[dayKey(d)] ?? 0);
    });
  }

  // ---------- water ----------
  int get todayWater => water[dayKey(DateTime.now())] ?? 0;
  Future<void> changeWater(int delta) async {
    final k = dayKey(DateTime.now());
    water[k] = ((water[k] ?? 0) + delta).clamp(0, 30);
    await _save('water', water);
    _changed();
  }

  // ---------- sleep ----------
  Future<void> startSleep() async {
    sleepStartedAt = DateTime.now();
    await _prefs.setString('sleepStartedAt', sleepStartedAt!.toIso8601String());
    _changed();
  }

  Future<SleepLog?> stopSleep(int quality) async {
    if (sleepStartedAt == null) return null;
    final log = SleepLog(start: sleepStartedAt!, end: DateTime.now(), quality: quality);
    sleepStartedAt = null;
    await _prefs.remove('sleepStartedAt');
    await addSleep(log);
    return log;
  }

  Future<void> cancelSleep() async {
    sleepStartedAt = null;
    await _prefs.remove('sleepStartedAt');
    _changed();
  }

  Future<void> addSleep(SleepLog log) async {
    sleepLogs.add(log);
    sleepLogs.sort((a, b) => b.end.compareTo(a.end));
    await _save('sleep', sleepLogs);
    _changed();
  }

  Future<void> removeSleep(SleepLog log) async {
    sleepLogs.remove(log);
    await _save('sleep', sleepLogs);
    _changed();
  }

  SleepLog? get lastSleep => sleepLogs.isEmpty ? null : sleepLogs.first;

  /// Hours slept, attributed to the day the sleep ended.
  List<MapEntry<DateTime, double>> lastDaysSleep(int n) {
    final now = DateTime.now();
    return List.generate(n, (i) {
      final d = DateTime(now.year, now.month, now.day).subtract(Duration(days: n - 1 - i));
      final hrs = sleepLogs
          .where((l) => dayKey(l.end) == dayKey(d))
          .fold<double>(0, (s, l) => s + l.hours);
      return MapEntry(d, hrs);
    });
  }

  // ---------- programs ----------
  bool isEnrolled(String id) => enrolledPrograms.containsKey(id);

  Future<void> enroll(String id) async {
    enrolledPrograms[id] = DateTime.now().toIso8601String();
    await _save('programs', enrolledPrograms);
    _changed();
  }

  Future<void> leaveProgram(String id) async {
    enrolledPrograms.remove(id);
    programTasks.removeWhere((k, _) => k.startsWith('$id|'));
    await _save('programs', enrolledPrograms);
    await _save('programTasks', programTasks);
    _changed();
  }

  List<int> tasksDone(String id, [DateTime? day]) =>
      programTasks['$id|${dayKey(day ?? DateTime.now())}'] ?? [];

  Future<void> toggleTask(String id, int index) async {
    final key = '$id|${dayKey(DateTime.now())}';
    final list = programTasks[key] ?? [];
    list.contains(index) ? list.remove(index) : list.add(index);
    programTasks[key] = list;
    await _save('programTasks', programTasks);
    _changed();
  }

  int programDaysActive(String id) =>
      programTasks.keys.where((k) => k.startsWith('$id|') && programTasks[k]!.isNotEmpty).length;

  // ---------- support ----------
  Future<void> addTicket(SupportTicket t) async {
    tickets.insert(0, t);
    await _save('tickets', tickets);
    _changed();
  }
}

final store = AppStore();
