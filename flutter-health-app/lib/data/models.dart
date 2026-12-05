// Plain data models for HealthApp. Everything is stored locally as JSON.

String newId(String prefix) =>
    '$prefix${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';

class UserProfile {
  String name;
  String email;
  String phone;
  bool isCorporate;
  String company;
  String employeeId;
  String gender;
  String bloodGroup;
  DateTime? dob;
  double heightCm;
  double weightKg;

  UserProfile({
    required this.name,
    required this.email,
    required this.phone,
    this.isCorporate = false,
    this.company = '',
    this.employeeId = '',
    this.gender = 'Male',
    this.bloodGroup = 'O+',
    this.dob,
    this.heightCm = 170,
    this.weightKg = 70,
  });

  String get firstName => name.trim().split(' ').first;
  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        'phone': phone,
        'isCorporate': isCorporate,
        'company': company,
        'employeeId': employeeId,
        'gender': gender,
        'bloodGroup': bloodGroup,
        'dob': dob?.toIso8601String(),
        'heightCm': heightCm,
        'weightKg': weightKg,
      };

  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        name: j['name'] ?? '',
        email: j['email'] ?? '',
        phone: j['phone'] ?? '',
        isCorporate: j['isCorporate'] ?? false,
        company: j['company'] ?? '',
        employeeId: j['employeeId'] ?? '',
        gender: j['gender'] ?? 'Male',
        bloodGroup: j['bloodGroup'] ?? 'O+',
        dob: j['dob'] != null ? DateTime.tryParse(j['dob']) : null,
        heightCm: (j['heightCm'] ?? 170).toDouble(),
        weightKg: (j['weightKg'] ?? 70).toDouble(),
      );
}

class FamilyMember {
  String id;
  String name;
  String relation;
  int age;
  String gender;

  FamilyMember(
      {required this.id,
      required this.name,
      required this.relation,
      required this.age,
      required this.gender});

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'relation': relation, 'age': age, 'gender': gender};
  factory FamilyMember.fromJson(Map<String, dynamic> j) => FamilyMember(
      id: j['id'],
      name: j['name'],
      relation: j['relation'],
      age: j['age'],
      gender: j['gender']);
}

enum ApptStatus { upcoming, completed, cancelled }

class Appointment {
  String id;
  String category; // Doctor Consultation, Lab Test, Health Checkup, Vision, Dental
  String title;
  String provider;
  String patient;
  String mode; // Video, In-clinic, Home collection, At centre
  DateTime dateTime;
  double amount;
  ApptStatus status;
  String notes;

  Appointment({
    required this.id,
    required this.category,
    required this.title,
    required this.provider,
    required this.patient,
    required this.mode,
    required this.dateTime,
    required this.amount,
    this.status = ApptStatus.upcoming,
    this.notes = '',
  });

  bool get isUpcoming =>
      status == ApptStatus.upcoming && dateTime.isAfter(DateTime.now().subtract(const Duration(hours: 1)));

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'title': title,
        'provider': provider,
        'patient': patient,
        'mode': mode,
        'dateTime': dateTime.toIso8601String(),
        'amount': amount,
        'status': status.index,
        'notes': notes,
      };
  factory Appointment.fromJson(Map<String, dynamic> j) => Appointment(
        id: j['id'],
        category: j['category'],
        title: j['title'],
        provider: j['provider'],
        patient: j['patient'],
        mode: j['mode'],
        dateTime: DateTime.parse(j['dateTime']),
        amount: (j['amount'] ?? 0).toDouble(),
        status: ApptStatus.values[j['status'] ?? 0],
        notes: j['notes'] ?? '',
      );
}

class CartItem {
  String id;
  String name;
  double price;
  int qty;
  CartItem({required this.id, required this.name, required this.price, this.qty = 1});
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'price': price, 'qty': qty};
  factory CartItem.fromJson(Map<String, dynamic> j) => CartItem(
      id: j['id'], name: j['name'], price: (j['price']).toDouble(), qty: j['qty']);
}

class PharmacyOrder {
  String id;
  List<CartItem> items;
  double total;
  DateTime date;
  String address;
  String status; // Placed, Packed, Shipped, Delivered, Cancelled
  bool prescriptionAttached;

  PharmacyOrder({
    required this.id,
    required this.items,
    required this.total,
    required this.date,
    required this.address,
    this.status = 'Placed',
    this.prescriptionAttached = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'items': items.map((e) => e.toJson()).toList(),
        'total': total,
        'date': date.toIso8601String(),
        'address': address,
        'status': status,
        'rx': prescriptionAttached,
      };
  factory PharmacyOrder.fromJson(Map<String, dynamic> j) => PharmacyOrder(
        id: j['id'],
        items: (j['items'] as List).map((e) => CartItem.fromJson(e)).toList(),
        total: (j['total']).toDouble(),
        date: DateTime.parse(j['date']),
        address: j['address'],
        status: j['status'],
        prescriptionAttached: j['rx'] ?? false,
      );
}

class ClaimStage {
  String label;
  DateTime? at;
  ClaimStage(this.label, this.at);
  Map<String, dynamic> toJson() => {'label': label, 'at': at?.toIso8601String()};
  factory ClaimStage.fromJson(Map<String, dynamic> j) =>
      ClaimStage(j['label'], j['at'] != null ? DateTime.parse(j['at']) : null);
}

class Claim {
  String id;
  String type; // OPD Reimbursement, Hospitalization (Reimbursement), Cashless
  String patient;
  String hospital;
  DateTime treatmentDate;
  double amount;
  double approvedAmount;
  String description;
  List<String> documents;
  String status; // Submitted, Under review, Approved, Settled, Rejected
  List<ClaimStage> stages;
  DateTime submittedOn;

  Claim({
    required this.id,
    required this.type,
    required this.patient,
    required this.hospital,
    required this.treatmentDate,
    required this.amount,
    this.approvedAmount = 0,
    required this.description,
    required this.documents,
    required this.status,
    required this.stages,
    required this.submittedOn,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'patient': patient,
        'hospital': hospital,
        'treatmentDate': treatmentDate.toIso8601String(),
        'amount': amount,
        'approvedAmount': approvedAmount,
        'description': description,
        'documents': documents,
        'status': status,
        'stages': stages.map((e) => e.toJson()).toList(),
        'submittedOn': submittedOn.toIso8601String(),
      };
  factory Claim.fromJson(Map<String, dynamic> j) => Claim(
        id: j['id'],
        type: j['type'],
        patient: j['patient'],
        hospital: j['hospital'],
        treatmentDate: DateTime.parse(j['treatmentDate']),
        amount: (j['amount']).toDouble(),
        approvedAmount: (j['approvedAmount'] ?? 0).toDouble(),
        description: j['description'] ?? '',
        documents: List<String>.from(j['documents'] ?? []),
        status: j['status'],
        stages: (j['stages'] as List).map((e) => ClaimStage.fromJson(e)).toList(),
        submittedOn: DateTime.parse(j['submittedOn']),
      );
}

class BankDetails {
  String holder;
  String accountNumber;
  String ifsc;
  String bankName;
  BankDetails(
      {required this.holder,
      required this.accountNumber,
      required this.ifsc,
      required this.bankName});
  String get masked => accountNumber.length > 4
      ? 'XXXX${accountNumber.substring(accountNumber.length - 4)}'
      : accountNumber;
  Map<String, dynamic> toJson() =>
      {'holder': holder, 'acc': accountNumber, 'ifsc': ifsc, 'bank': bankName};
  factory BankDetails.fromJson(Map<String, dynamic> j) => BankDetails(
      holder: j['holder'], accountNumber: j['acc'], ifsc: j['ifsc'], bankName: j['bank']);
}

class SleepLog {
  DateTime start;
  DateTime end;
  int quality; // 1..5
  SleepLog({required this.start, required this.end, this.quality = 3});
  Duration get duration => end.difference(start);
  double get hours => duration.inMinutes / 60.0;
  Map<String, dynamic> toJson() =>
      {'start': start.toIso8601String(), 'end': end.toIso8601String(), 'q': quality};
  factory SleepLog.fromJson(Map<String, dynamic> j) => SleepLog(
      start: DateTime.parse(j['start']), end: DateTime.parse(j['end']), quality: j['q'] ?? 3);
}

class SupportTicket {
  String id;
  String subject;
  String category;
  String message;
  DateTime createdAt;
  String status;
  SupportTicket(
      {required this.id,
      required this.subject,
      required this.category,
      required this.message,
      required this.createdAt,
      this.status = 'Open'});
  Map<String, dynamic> toJson() => {
        'id': id,
        'subject': subject,
        'category': category,
        'message': message,
        'createdAt': createdAt.toIso8601String(),
        'status': status
      };
  factory SupportTicket.fromJson(Map<String, dynamic> j) => SupportTicket(
      id: j['id'],
      subject: j['subject'],
      category: j['category'],
      message: j['message'],
      createdAt: DateTime.parse(j['createdAt']),
      status: j['status']);
}
