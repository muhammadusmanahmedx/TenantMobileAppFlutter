# TenantApp (Hostelized) — Project Overview

This document describes the mobile/web Flutter application in this repository (branded "Hostelized" in-app). It explains what the app does, its main features, architecture highlights, developer/build instructions, and troubleshooting tips.

---

**Project purpose**

- TenantApp (Hostelized) is a cross-platform Flutter application for hostel management and tenant self-service. It provides students (tenants) the ability to register, view/manage dues, request services, view weekly mess menus, and receive notifications.

**Platforms supported**

- Android (release APK produced by `flutter build apk --release`)
- iOS (Xcode project available under `ios/`)
- Web (Chrome/Edge; `flutter run -d chrome` works)
- Desktop targets (Windows/Mac/Linux) have platform folders but primary focus is mobile & web.

---

**User-facing features**

- Authentication
  - Firebase Authentication for email-based sign-in/registration flows.
  - Registration includes multi-step form, image uploads (profile, CNIC front/back), emergency contact, and room selection.

- Profile & Dashboard
  - Home screen shows tenant profile, personal ID, study program, roll number, and dues summary.
  - Profile images are uploaded to Cloudinary and persisted in Firestore (profileImageUrl, cnicFrontImageUrl, cnicBackImageUrl).

- Dues and Payments
  - Dues are read from Firestore; user sees itemized dues with amount, discount, fines, and total.
  - Payment flows include integration points for Stripe; note that Stripe is not used on web in this project (guarded checks are present).

- Services & Tickets
  - Service request screen (Electrician, Cleaning, Carpentry, etc.) with ticket generation and Firestore persistence.
  - Ticket list and rating/review dialogs.

- Mess Menu & Reviews
  - Weekly mess menu screen and the ability to leave reviews for mess items.

- Notifications
  - In-app notifications indicator for unread items; notification details screen.

- Admin / Cloud Functions
  - Some server-side logic and Firestore triggers live under `functions/` — used for automation and integration with the backend.

---

**Key technical decisions & integration points**

- Flutter multi-platform UI: Widgets & stateful screens live in `lib/screens/`.
- Cloudinary: used for image hosting to support web and mobile uploads reliably across platforms.
- Firebase: Firestore for data, Firebase Auth for authentication, (optional) Cloud Functions in `functions/`.
- Stripe: Payment SDK included for Android/iOS; web is detected and Stripe initialization is skipped for web builds.
- Android native toolchain: Gradle, R8 code shrinker, CMake/NDK used by some plugins. There are custom `proguard` rules in `android/app/proguard-rules.pro` to silence R8 warnings for Stripe push-provisioning and related libs.

---

**Repository structure (high-level)**

- `lib/` — Flutter Dart sources
  - `main.dart` — app entrypoint
  - `screens/` — UI screens (auth, home, mess, services, payments...)
  - `services/` — abstractions for Cloudinary uploads, auth, caching
  - `models/`, `utils/`, `config/` — supporting code

- `android/`, `ios/`, `web/`, `windows/`, `linux/`, `macos/` — platform-specific code and configuration
- `functions/` — Firebase Cloud Functions and server-side JS
- `build/` — generated build artifacts

---

**Notable code & files to inspect**

- `lib/screens/auth/register_step1.dart` — Step 1 registration form; validations added and lifecycle fixes to keep rooms list consistent when returning to the screen.
- `lib/screens/auth/register_step2.dart` — Image picking, validation, and callbacks to parent `AuthScreen` to persist images immediately.
- `lib/screens/auth/auth_screen.dart` — Parent orchestrator for registration steps and state persistence across steps.
- `lib/screens/services_screen.dart` — Service ticket UI; used as a reference for AppBar/layout consistency.
- `lib/screens/home_screen.dart` — Dashboard / Home AppBar was aligned to match `services_screen` structure (left image, centered title).
- `lib/services/*` — Cloudinary and other backend integration helpers.
- `android/app/proguard-rules.pro` and `android/app/build.gradle.kts` — R8/proguard configuration for release builds.

---

**How registration & image upload work (summary)**

1. User starts registration on `AuthScreen`, fills Step 1 (personal data, hostel, room selection). Step 1 contains validation logic that blocks navigation unless required fields are valid.
2. Step 2 allows capturing/uploading images: profile photo, CNIC front, CNIC back. Images are uploaded to Cloudinary (web-compatible flow implemented) and the upload URL is stored in Firestore.
3. To prevent lost images when re-creating Step 2 state (navigating back and forth), the child step calls parent callbacks (`onProfileImageChanged`, `onCnicFrontImageChanged`, `onCnicBackImageChanged`) immediately after a pick/upload — parent `AuthScreen` becomes single source of truth for those image files/URLs.
4. The Register action validates presence of images and blocks submission until required images are uploaded.

---

**Build instructions**

Prerequisites
- Flutter SDK (matching the project SDK version used in CI). Run `flutter --version` to verify.
- Android SDK + Android Studio recommended for Android builds.
- For Android release: ensure `CMake` and `NDK` are installed in the Android SDK if you use native plugins that require them.

Quick commands
- Run on Chrome (web):

```powershell
flutter run -d chrome
```

- Run on Windows desktop (if configured):

```powershell
flutter run -d windows
```

- Build debug APK (local testing):

```powershell
flutter build apk --debug
```

- Build release APK:

```powershell
flutter build apk --release
```

After the release build (performed previously in this repo), the APK artifact is at:

```
build\app\outputs\flutter-apk\app-release.apk
```

Release signing
- The repository currently produces an unsigned or locally signed APK. To publish to Play Store, configure a keystore and update `android/app/build.gradle.kts` signingConfigs. Provide the keystore file, alias, and passwords, or I can add the snippet for you.

---

**Known build/tooling notes & troubleshooting**

- CMake issues: If you see "Could not find CMAKE_ROOT" during the native build, reinstall CMake via Android SDK Manager and ensure `D:\Android\Sdk\cmake\<version>` contains `share/cmake-<version>`.
- R8 / Proguard: Release builds use R8 minification. Stripe and other Android libraries may produce missing-class or -dontwarn suggestions. A temporary `android/app/proguard-rules.pro` was added to silence Stripe push-provisioning warnings; consider tightening rules to the minimum needed before publishing.
- If the release build fails complaining about R8 missing rules, re-run `flutter build apk --release` and inspect the generated `build/.../missing_rules.txt` — use that to craft targeted keep/dontwarn rules.
- setState after dispose: some widgets log "setState() called after dispose()" — ensure listeners are disposed and `mounted` checks are used before setState (some occurrences were found in screens like MessScreen; consider auditing listeners in initState/dispose pairs).

---

**Testing & QA**

- Manual test flows to exercise:
  - Full registration (Step 1 and Step 2) on web & Android — verify Cloudinary uploads and Firestore fields.
  - Dues display & Pay Now (if payment flows are available) — validate Stripe integration on Android/iOS.
  - Service ticket creation and review flow.
  - Notifications (unread indicator) and notification screen navigation.

- Suggested automated checks:
  - `dart analyze` to catch static issues.
  - Add widget tests for registration flow and home screen rendering in `test/`.

---

**Security & privacy considerations**

- Sensitive images (CNIC) are uploaded to Cloudinary — ensure Cloudinary account has appropriate access controls and that URLs are not publicly listing private info unless intended.
- Use proper Firebase Storage / Firestore security rules to limit access to user-owned documents.
- Never commit keystore passwords or signing credentials to source control.

---

**Open / future work**

- Tighten `proguard` rules to be minimal instead of broad `-keep` entries.
- Add CI workflows (GitHub Actions) to run `dart analyze`, tests, and `flutter build` for PRs.
- Add production release signing configuration to `android/app/build.gradle.kts` (requires keystore info).
- UX polish: auto-scroll to invalid input when validation fails, cache temporary images to survive app restarts.
- Dependency upgrades: several packages have newer versions available; test and upgrade them carefully.

---

**Where the logo / app name are configured**

- App icon and launcher metadata: `android/app/src/main/AndroidManifest.xml`, `ios/Runner/` asset catalogs, and `web/manifest.json`.
- In-app title strings are controlled in the AppBar widgets found in `lib/screens/*` (e.g., `home_screen.dart`, `services_screen.dart`). The app name that shows on devices depends on platform manifests.

---

If you'd like, I can:
- Produce a shorter `README.md` from this doc for the repository root.
- Add a `CONTRIBUTING.md` with build & test steps for other developers.
- Tighten proguard rules and add a release signing snippet (you can supply keystore details securely).

Tell me which follow-up you'd like and I will implement it next.