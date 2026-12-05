// Sample catalog data. In a production app this would come from a backend API.
import 'package:flutter/material.dart';

class Doctor {
  final String id, name, specialty, qualification, clinic, languages;
  final int experience;
  final double rating, fee;
  final bool video;
  const Doctor(this.id, this.name, this.specialty, this.qualification, this.clinic,
      this.experience, this.rating, this.fee, this.languages,
      {this.video = true});
}

const specialties = [
  'All',
  'General Physician',
  'Pediatrician',
  'Dermatologist',
  'Gynecologist',
  'Cardiologist',
  'Orthopedic',
  'Psychiatrist',
  'ENT',
  'Dietitian',
];

const doctors = <Doctor>[
  Doctor('d1', 'Dr. Ananya Rao', 'General Physician', 'MBBS, MD (Medicine)', 'CityCare Clinic, Koramangala', 12, 4.8, 400, 'English, Hindi, Kannada'),
  Doctor('d2', 'Dr. Vikram Mehta', 'General Physician', 'MBBS', 'Wellspring Health, Andheri', 7, 4.5, 300, 'English, Hindi, Marathi'),
  Doctor('d3', 'Dr. Sara Thomas', 'Pediatrician', 'MBBS, DCH', 'Little Steps Children Clinic', 10, 4.9, 500, 'English, Malayalam'),
  Doctor('d4', 'Dr. Rohan Kapoor', 'Dermatologist', 'MBBS, MD (Dermatology)', 'SkinFirst Clinic, Saket', 9, 4.6, 600, 'English, Hindi'),
  Doctor('d5', 'Dr. Meera Iyer', 'Gynecologist', 'MBBS, MS (OBG)', 'Bloom Women\'s Centre', 15, 4.8, 700, 'English, Tamil, Hindi'),
  Doctor('d6', 'Dr. Arjun Singh', 'Cardiologist', 'MBBS, MD, DM (Cardiology)', 'HeartLine Hospital', 18, 4.9, 900, 'English, Hindi, Punjabi', video: false),
  Doctor('d7', 'Dr. Kavya Nair', 'Orthopedic', 'MBBS, MS (Ortho)', 'BoneWell Clinic', 11, 4.4, 650, 'English, Malayalam'),
  Doctor('d8', 'Dr. Farhan Ali', 'Psychiatrist', 'MBBS, MD (Psychiatry)', 'MindSpace Clinic', 8, 4.7, 800, 'English, Hindi, Urdu'),
  Doctor('d9', 'Dr. Priya Desai', 'ENT', 'MBBS, MS (ENT)', 'ClearSound ENT Centre', 13, 4.5, 550, 'English, Gujarati, Hindi'),
  Doctor('d10', 'Ms. Neha Gupta', 'Dietitian', 'MSc Nutrition, RD', 'NutriLife Studio', 6, 4.6, 350, 'English, Hindi'),
  Doctor('d11', 'Dr. Suresh Babu', 'General Physician', 'MBBS, DNB', 'Sunrise Polyclinic', 20, 4.7, 450, 'English, Telugu, Tamil'),
];

class LabTest {
  final String id, name, description, sample, tat;
  final int parameters;
  final double price, mrp;
  final bool isPackage, fasting;
  const LabTest(this.id, this.name, this.description, this.parameters, this.price, this.mrp,
      {this.isPackage = false, this.fasting = false, this.sample = 'Blood', this.tat = '24 hrs'});
}

const labTests = <LabTest>[
  LabTest('l1', 'Full Body Checkup – Essential', 'CBC, Lipid, Liver, Kidney, Thyroid, Blood Sugar, Urine routine', 72, 1499, 3200, isPackage: true, fasting: true),
  LabTest('l2', 'Full Body Checkup – Advanced', 'Essential + Vitamin D, B12, Iron studies, HbA1c', 92, 2499, 5400, isPackage: true, fasting: true, tat: '48 hrs'),
  LabTest('l3', 'Diabetes Care Package', 'Fasting sugar, PP sugar, HbA1c, Kidney profile, Urine microalbumin', 28, 899, 1800, isPackage: true, fasting: true),
  LabTest('l4', 'Heart Health Package', 'Lipid profile, hs-CRP, Apolipoprotein A1/B, Homocysteine', 16, 1799, 3500, isPackage: true, fasting: true),
  LabTest('l5', 'Women Wellness Package', 'CBC, Thyroid, Iron, Vitamin D, Calcium, Hormone panel', 45, 1999, 4100, isPackage: true),
  LabTest('l6', 'Complete Blood Count (CBC)', 'Hemoglobin, RBC, WBC, Platelets and indices', 24, 299, 500),
  LabTest('l7', 'Thyroid Profile (T3, T4, TSH)', 'Screens for hypo / hyperthyroidism', 3, 399, 750),
  LabTest('l8', 'HbA1c', '3-month average blood sugar', 1, 349, 600),
  LabTest('l9', 'Lipid Profile', 'Cholesterol, HDL, LDL, Triglycerides', 8, 449, 900, fasting: true),
  LabTest('l10', 'Vitamin D (25-OH)', 'Vitamin D level', 1, 699, 1400),
  LabTest('l11', 'Vitamin B12', 'Vitamin B12 level', 1, 549, 1000),
  LabTest('l12', 'Liver Function Test', 'SGOT, SGPT, Bilirubin, Proteins', 11, 499, 950),
  LabTest('l13', 'Kidney Function Test', 'Urea, Creatinine, Uric acid, Electrolytes', 9, 549, 1000),
  LabTest('l14', 'Urine Routine', 'Physical, chemical and microscopic exam', 18, 149, 300, sample: 'Urine'),
];

class Medicine {
  final String id, name, maker, pack, category;
  final double price, mrp;
  final bool rxRequired;
  const Medicine(this.id, this.name, this.maker, this.pack, this.category, this.price, this.mrp,
      {this.rxRequired = false});
}

const medicineCategories = ['All', 'Fever & Pain', 'Diabetes', 'Heart', 'Vitamins', 'Cold & Cough', 'Skin Care', 'Digestive', 'First Aid'];

const medicines = <Medicine>[
  Medicine('m1', 'Paracetamol 650mg', 'Generic Pharma', 'Strip of 15 tablets', 'Fever & Pain', 32, 35),
  Medicine('m2', 'Ibuprofen 400mg', 'Generic Pharma', 'Strip of 10 tablets', 'Fever & Pain', 28, 32),
  Medicine('m3', 'Metformin 500mg', 'Generic Pharma', 'Strip of 20 tablets', 'Diabetes', 45, 52, rxRequired: true),
  Medicine('m4', 'Glucometer Test Strips', 'CheckWell', 'Box of 50 strips', 'Diabetes', 799, 999),
  Medicine('m5', 'Atorvastatin 10mg', 'Generic Pharma', 'Strip of 15 tablets', 'Heart', 89, 110, rxRequired: true),
  Medicine('m6', 'Amlodipine 5mg', 'Generic Pharma', 'Strip of 15 tablets', 'Heart', 38, 45, rxRequired: true),
  Medicine('m7', 'Vitamin D3 60000 IU', 'NutriPlus', 'Strip of 4 capsules', 'Vitamins', 129, 150),
  Medicine('m8', 'Multivitamin Daily', 'NutriPlus', 'Bottle of 60 tablets', 'Vitamins', 399, 499),
  Medicine('m9', 'Vitamin C 500mg Chewable', 'NutriPlus', 'Strip of 15 tablets', 'Vitamins', 55, 65),
  Medicine('m10', 'Cough Syrup (Sugar Free)', 'ReliefCare', 'Bottle of 100 ml', 'Cold & Cough', 115, 130),
  Medicine('m11', 'Cetirizine 10mg', 'Generic Pharma', 'Strip of 10 tablets', 'Cold & Cough', 22, 25),
  Medicine('m12', 'Steam Inhaler Capsules', 'ReliefCare', 'Strip of 10 capsules', 'Cold & Cough', 60, 70),
  Medicine('m13', 'Moisturising Lotion', 'DermaSoft', 'Bottle of 200 ml', 'Skin Care', 349, 420),
  Medicine('m14', 'Sunscreen SPF 50', 'DermaSoft', 'Tube of 50 g', 'Skin Care', 450, 525),
  Medicine('m15', 'Antacid Gel', 'GutEase', 'Bottle of 170 ml', 'Digestive', 99, 115),
  Medicine('m16', 'ORS Electrolyte Powder', 'GutEase', 'Pack of 5 sachets', 'Digestive', 75, 90),
  Medicine('m17', 'Antiseptic Liquid', 'SafeHands', 'Bottle of 250 ml', 'First Aid', 140, 160),
  Medicine('m18', 'Adhesive Bandages', 'SafeHands', 'Pack of 20', 'First Aid', 60, 75),
];

class CheckupPackage {
  final String id, name, description;
  final int tests;
  final double price;
  final bool corporateFree;
  const CheckupPackage(this.id, this.name, this.description, this.tests, this.price,
      {this.corporateFree = false});
}

const checkupPackages = <CheckupPackage>[
  CheckupPackage('c1', 'Annual Health Checkup (Employer sponsored)', 'Physician consult, ECG, Chest X-ray, CBC, Lipid, Sugar, Liver, Kidney, Thyroid, Urine, Eye & Dental screening', 68, 3500, corporateFree: true),
  CheckupPackage('c2', 'Executive Health Checkup', 'AHC + TMT, 2D Echo, Ultrasound abdomen, Vitamin panel, Dietitian consult', 95, 7999),
  CheckupPackage('c3', 'Senior Citizen Checkup', 'AHC + Bone density, PSA / Pap smear, Cardiac markers, Hearing test', 88, 5999),
];

const diagnosticCentres = [
  'HealthPoint Diagnostics – Indiranagar',
  'PrimeLab Wellness – Whitefield',
  'CareScan Centre – HSR Layout',
  'MetroHealth Diagnostics – Powai',
  'LifeCheck Labs – Gurugram Sec 29',
];

class ServiceProvider {
  final String id, name, location, offer;
  final double rating, price;
  const ServiceProvider(this.id, this.name, this.location, this.rating, this.price, this.offer);
}

const visionProviders = <ServiceProvider>[
  ServiceProvider('v1', 'ClearView Eye Care', 'Indiranagar, Bengaluru', 4.6, 0, 'Free eye test + 20% off frames'),
  ServiceProvider('v2', 'Focus Optics & Eye Clinic', 'Andheri West, Mumbai', 4.4, 199, 'Comprehensive eye exam'),
  ServiceProvider('v3', 'BrightSight Vision Centre', 'Connaught Place, Delhi', 4.7, 299, 'Eye exam + retina scan'),
  ServiceProvider('v4', 'iCare Eye Hospital', 'Banjara Hills, Hyderabad', 4.5, 0, 'Free vision screening'),
];

const dentalProviders = <ServiceProvider>[
  ServiceProvider('t1', 'SmileCraft Dental', 'Koramangala, Bengaluru', 4.8, 0, 'Free consult + scaling at ₹699'),
  ServiceProvider('t2', 'PearlWhite Dental Studio', 'Bandra, Mumbai', 4.5, 299, 'Dental check-up + X-ray'),
  ServiceProvider('t3', 'Tooth & Co. Clinic', 'Vasant Kunj, Delhi', 4.6, 199, 'Consult + oral hygiene kit'),
  ServiceProvider('t4', 'BrightBite Dental Care', 'Anna Nagar, Chennai', 4.4, 0, 'Free dental screening'),
];

class Hospital {
  final String name, city, address, type;
  final bool cashless;
  const Hospital(this.name, this.city, this.address, this.type, {this.cashless = true});
}

const networkHospitals = <Hospital>[
  Hospital('Sunrise Multispeciality Hospital', 'Bengaluru', 'Outer Ring Road, Marathahalli', 'Multispeciality'),
  Hospital('HeartLine Hospital', 'Bengaluru', 'Bannerghatta Road', 'Cardiac'),
  Hospital('CityCare Hospital', 'Mumbai', 'SV Road, Andheri West', 'Multispeciality'),
  Hospital('Lotus Women & Child Hospital', 'Mumbai', 'Linking Road, Bandra', 'Maternity'),
  Hospital('Capital Medical Institute', 'Delhi', 'Ring Road, Lajpat Nagar', 'Multispeciality'),
  Hospital('BoneWell Ortho Hospital', 'Delhi', 'Dwarka Sector 10', 'Orthopedic'),
  Hospital('Deccan General Hospital', 'Hyderabad', 'Jubilee Hills Road No. 36', 'Multispeciality'),
  Hospital('Coastal Care Hospital', 'Chennai', 'OMR, Thoraipakkam', 'Multispeciality'),
  Hospital('Riverside Eye Hospital', 'Pune', 'Baner Road', 'Eye care', cashless: false),
  Hospital('Greenfield Hospital', 'Pune', 'Kharadi Bypass', 'Multispeciality'),
];

const companies = [
  'Acme Technologies Pvt Ltd',
  'BlueRiver Solutions',
  'Northwind Analytics',
  'Orbit Manufacturing Ltd',
  'Zenith Financial Services',
  'Other (not listed)',
];

class WellnessProgram {
  final String id, title, subtitle, description;
  final int weeks;
  final IconData icon;
  final Color color;
  final List<String> dailyTasks;
  const WellnessProgram(this.id, this.title, this.subtitle, this.description, this.weeks,
      this.icon, this.color, this.dailyTasks);
}

const programs = <WellnessProgram>[
  WellnessProgram(
      'p1',
      'Diabetes Prevention',
      'Lower your risk with small daily habits',
      'A 12-week lifestyle program focusing on balanced meals, daily movement and sugar awareness. Ideal if you have a family history of diabetes or borderline sugar levels.',
      12,
      Icons.bloodtype_outlined,
      Color(0xFFE57373),
      ['Walk at least 30 minutes', 'No sugary drinks today', 'Half plate vegetables at lunch', 'Check portion sizes at dinner']),
  WellnessProgram(
      'p2',
      'Healthy Weight',
      'Sustainable weight management',
      'An 8-week program to build eating and activity habits that help you reach and keep a healthy weight — no crash diets.',
      8,
      Icons.monitor_weight_outlined,
      Color(0xFF64B5F6),
      ['Reach your step goal', 'Drink 8 glasses of water', 'Protein in every meal', 'No eating 2 hrs before bed']),
  WellnessProgram(
      'p3',
      'Heart Health',
      'Keep your heart strong',
      'A 10-week program covering blood pressure, cholesterol-friendly food, stress and cardio activity.',
      10,
      Icons.favorite_outline,
      Color(0xFFF06292),
      ['20 minutes of cardio', 'Limit salt today', 'Eat a fruit', '5 minutes deep breathing']),
  WellnessProgram(
      'p4',
      'Mindfulness & Stress',
      'Calm mind, better focus',
      'A 6-week guided program to reduce stress and improve sleep with short daily practices.',
      6,
      Icons.self_improvement,
      Color(0xFF9575CD),
      ['10 minutes meditation', 'Write 3 things you are grateful for', 'Screen-free last hour before bed', 'Take a mindful walk']),
  WellnessProgram(
      'p5',
      'Better Sleep',
      'Fix your sleep schedule',
      'A 4-week program to set a consistent sleep routine and improve sleep quality.',
      4,
      Icons.bedtime_outlined,
      Color(0xFF4DB6AC),
      ['Sleep by your target bedtime', 'No caffeine after 3 PM', 'Get 15 minutes of daylight', 'Log your sleep']),
];

const healthTips = [
  'A 10-minute walk after meals helps control blood sugar spikes.',
  'Aim for 7–9 hours of sleep. Consistent bed and wake times matter more than you think.',
  'Thirsty? You are already mildly dehydrated — keep a bottle at your desk.',
  'Take a 2-minute stretch break every hour you sit.',
  'Fill half your plate with vegetables for an easy nutrition win.',
  'Annual health checkups catch silent conditions like high BP and diabetes early.',
  'Deep breathing for 5 minutes can noticeably lower stress levels.',
];

const faqs = [
  ['How do I book a doctor consultation?', 'Go to Services → Doctor Consultation, choose a specialty and doctor, pick video or in-clinic, select a slot and confirm.'],
  ['How do I submit an OPD reimbursement claim?', 'Add your bank details first (Profile → Bank Details). Then go to Insurance → Submit Claim, fill in the treatment details, tick the documents you have and submit.'],
  ['Where can I see my booked appointments?', 'Services → My Appointments, or the Upcoming card on the Home screen. You can reschedule or cancel upcoming bookings from there.'],
  ['How is my step count measured?', 'HealthApp uses your phone\'s built-in step sensor. Allow the Physical Activity permission when asked. Steps are counted while the phone is with you.'],
  ['Is my data shared with anyone?', 'No. In this version, all your data is stored only on your device.'],
  ['How do I book my Annual Health Checkup?', 'Services → Health Checkup. Corporate users get the employer-sponsored package free of cost.'],
];
