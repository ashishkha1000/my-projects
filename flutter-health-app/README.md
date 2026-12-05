<p align="center">
  <img src="screenshots/app_icon.png" width="110" alt="HealthApp icon" />
</p>

<h1 align="center">Flutter Health App</h1>

<p align="center">
  <b>HealthApp</b>: an all-in-one wellness and healthcare app for corporate employees and individuals, built with Flutter.<br/>
  Book doctors, lab tests, medicines and health checkups, manage insurance claims, and track steps, sleep and water.
</p>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.24-02569B?logo=flutter" />
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.5-0175C2?logo=dart" />
  <img alt="Android" src="https://img.shields.io/badge/Android-5.0%2B-3DDC84?logo=android&logoColor=white" />
</p>

<p align="center">
  <a href="https://github.com/ashishkha1000/my-projects/releases/download/flutter-health-app-v1.0.0/HealthApp-v1.0.0.apk"><b>⬇ Download APK</b></a>
  &nbsp;•&nbsp;
  <a href="https://github.com/ashishkha1000/my-projects/releases/download/flutter-health-app-v1.0.0/HealthApp-Full-Flow.mp4"><b>▶ Watch the full app flow video</b></a>
</p>

---

## Screenshots

### Onboarding and sign-up
| Onboarding | Login | Register (corporate) | OTP |
|:---:|:---:|:---:|:---:|
| <img src="screenshots/01_onboarding.png" width="200"/> | <img src="screenshots/02_login.png" width="200"/> | <img src="screenshots/03_register.png" width="200"/> | <img src="screenshots/04_otp.png" width="200"/> |

### Home and care services
| Home | Doctors | Book a slot | Booking confirmed |
|:---:|:---:|:---:|:---:|
| <img src="screenshots/05_home.png" width="200"/> | <img src="screenshots/06_doctors.png" width="200"/> | <img src="screenshots/07_doctor_booking.png" width="200"/> | <img src="screenshots/08_appointment_confirmed.png" width="200"/> |

| Lab tests | Pharmacy | Health checkup | My appointments |
|:---:|:---:|:---:|:---:|
| <img src="screenshots/09_lab_tests.png" width="200"/> | <img src="screenshots/10_pharmacy.png" width="200"/> | <img src="screenshots/11_health_checkup.png" width="200"/> | <img src="screenshots/12_my_appointments.png" width="200"/> |

### Insurance
| Policy dashboard | Claim status | Network hospitals |
|:---:|:---:|:---:|
| <img src="screenshots/13_insurance.png" width="200"/> | <img src="screenshots/14_claim_status.png" width="200"/> | <img src="screenshots/15_network_hospitals.png" width="200"/> |

### Wellness and profile
| Step tracker | Sleep tracker | Wellness | Programs | Profile |
|:---:|:---:|:---:|:---:|:---:|
| <img src="screenshots/16_step_tracker.png" width="160"/> | <img src="screenshots/17_sleep_tracker.png" width="160"/> | <img src="screenshots/18_wellness.png" width="160"/> | <img src="screenshots/19_programs.png" width="160"/> | <img src="screenshots/20_profile.png" width="160"/> |

---

## Features

**Account**
- 3-page onboarding, login with a mobile number and OTP
- Corporate sign-up (company and employee ID) or individual sign-up, with form validation

**Care services**
- **Doctor consultation**: search and filter by specialty; video or in-clinic; book for yourself or a family member; date strip and time slots
- **Lab tests**: health packages and single tests, cart, home-collection address and PIN, collection slot, fasting notice
- **Pharmacy**: categories, search, quantity steppers, cart, prescription check for Rx items, free delivery over ₹499, order tracking and cancellation
- **Health checkup**: annual checkup, free for corporate users; choose package, centre, date and slot
- **Vision and dental care**: book at partner clinics
- **My Appointments**: upcoming and past bookings; reschedule, cancel, or join a video consultation

**Insurance**
- Policy card, sum-insured usage, e-card with covered members, policy benefits
- Bank details form with IFSC validation and bank name auto-fill
- Submit OPD, hospitalisation or pharmacy reimbursement claims, with a document checklist
- Claim status timeline (Submitted → Under review → Approved → Settled)
- Network hospital search with a city filter

**Wellness**
- Step counter that reads the phone's built-in step sensor through native Kotlin code; goal, distance, calories, 7-day chart
- Sleep tracker: one-tap sleep mode or a manual log, sleep quality rating, weekly chart and history
- Water intake tracker, BMI calculator, box-breathing exercise
- Preventive programs (diabetes, healthy weight, heart health, stress, sleep) with daily task check-lists

**Profile**
- Edit profile, family members (used as patients across the app), bank details
- Help and FAQ, support tickets, about, logout

> All data is stored on the device with `shared_preferences`; there is no backend.
> Doctors, tests, medicines and hospitals are sample data in `lib/data/catalog.dart`. The OTP is shown on screen in demo mode.

---

## Project structure

```
lib/
├── main.dart                   # App entry + RootGate (onboarding → login → main shell)
├── theme.dart                  # Colours, Material 3 theme, formatters
├── data/
│   ├── models.dart             # Data models with JSON (de)serialisation
│   ├── catalog.dart            # Sample doctors, tests, medicines, programs, hospitals
│   └── store.dart              # AppStore (ChangeNotifier) + local persistence
├── services/
│   └── step_service.dart       # Flutter side of the native step-counter bridge
├── widgets/
│   └── common.dart             # Progress ring, bar chart, date strip, slot picker, …
└── screens/
    ├── auth_screens.dart       # Splash, onboarding, login, OTP, register
    ├── main_shell.dart         # Bottom navigation, Home, Services, notifications
    ├── service_screens.dart    # Doctors, lab tests, pharmacy, checkup, vision/dental, appointments
    ├── insurance_screens.dart  # Policy, e-card, claims, bank details, hospitals
    ├── wellness_screens.dart   # Steps, sleep, water, BMI, breathing, programs
    └── profile_screens.dart    # Profile, family, help & support, about

android/app/src/main/kotlin/com/healthapp/healthapp/MainActivity.kt
                                # Native step counter (MethodChannel + EventChannel)
```

**Packages:** `shared_preferences` and `intl`. State uses Flutter's built-in `ChangeNotifier` + `ListenableBuilder`. The charts are drawn in-house, with no chart library.

---

## Getting started

```bash
cd my-projects/flutter-health-app
flutter pub get
flutter run                  # on a device or emulator
flutter build apk --release  # builds build/app/outputs/flutter-apk/app-release.apk
```

Tested with **Flutter 3.24.3**, **JDK 17** and **Gradle 8.7**.

- If your default Java is newer than 17, uncomment `org.gradle.java.home` in `android/gradle.properties` and point it at a JDK 17.
- On Windows, build from a short folder path (for example `C:\dev\flutter-health-app`). Very long paths can go over the 260-character limit during shader compilation.
- The release build is signed with the debug key. Add your own signing config before publishing.

---

## Credits

Icons are [Material Icons](https://fonts.google.com/icons) (Apache License 2.0). The app icon is original artwork.
