# Rohit Properties — PMC & PCMC

Premium real-estate Android app for **Rohit Properties** (Pune / PCMC). Built with Flutter 3.50 (Dart 3.14) and Firebase. App copy is in **Minglish** (English + Marathi).

- Android application ID: `com.rohitproperty.pcmcpmc`
- Owner / admin mobile: `+91 8390439957` (admin access comes from a Firebase custom claim, never from a client-side number check)
- Customer contact links (Call / WhatsApp) always target the owner number, but the number is **never shown** on any customer screen, share text, or enquiry message.

---

## What is in the app

**Customer (browsing works without login):**
- Splash, 5-tab shell (Home, Search, Post Property, Favourites, Profile)
- Home: banner carousel, category strip, featured / new / recommended rails, paginated "Recently Added", region filter (PMC / PCMC)
- Search: text search, presets, sort, advanced filter sheet (transaction, type, category, location, budget, BHK, area, furnishing, parking, possession, verified-only)
- Property detail: gallery, facts, amenities, price break-up, EMI calculator, map buttons, similar properties, fixed Call / WhatsApp bar, share
- Mobile-OTP login required before enquiries, favourites, listing, redevelopment and Joint Venture forms
- Favourites, notifications, profile (photo, name, mobile change via OTP, preferences, delete account request)
- My Listings (up to 5 photos) and My Enquiries
- Redevelopment and Joint Venture lead forms with WhatsApp hand-off
- Legal pages: Privacy Policy, Terms, Data Deletion

**Admin (in-app, only for the owner number):**
- `AdminGate` checks the `admin == true` ID-token custom claim via `AdminStatusNotifier`
- Dashboard stats, Properties list + editor (create / edit / upload / feature / delete), User Listings review (approve / reject / request info / notes), Leads (search, filter, status, notes, CSV export), Banners list + editor, App Settings (locations, categories, budgets, rates, notifications, Play Store URL), Broadcast notification

**Backend (`functions/index.js`, region `asia-south1`, Node 20):**
- Callables (all `enforceAppCheck: true`): `bootstrapAdmin`, `reviewUserListing`, `sendBroadcastNotification`, `requestAccountDeletion`
- Triggers: `onPropertyCreated`, `onLeadCreated`, `onUserListingCreated`, `onDeletionRequestCreated`
- Admin alerts go to the FCM topic `admin_alerts` without PII

---

## Project layout

```
lib/
  app.dart, main.dart
  core/        constants, theme, router (GoRouter), utils, widgets
  data/        models, repositories, services
  state/       Riverpod providers
  features/    auth, home, search, property, favourites, notifications,
               profile, contact, listings, leads, legal, admin
functions/     Cloud Functions (index.js) + seed script (seed.js, seed_assets/)
test/          unit + widget tests
preview/       static HTML preview (design mockup, not the Flutter app)
android/       Android project; google-services.json is NOT committed
firestore.rules, storage.rules, firestore.indexes.json, firebase.json
```

---

## What Deepak must do next

The app code is complete, but it needs a real Firebase project and Play Store signing. Nothing in this repo contains real credentials.

### 1. Create the Firebase project and add the Android app

1. Go to <https://console.firebase.google.com> and create a project (for example `rohit-properties`).
2. Add an **Android app** with package name `com.rohitproperty.pcmcpmc`.
3. Add SHA fingerprints (Project settings → Your apps → Add fingerprint):
   - **Debug SHA-1 and SHA-256**: from `cd android && ./gradlew signingReport` (or Android Studio → Gradle → Tasks → android → signingReport). A debug keystore lives at `~/.android/debug.keystore` on macOS/Linux, or `C:\Users\<You>\.android\debug.keystore` on Windows.
   - **Release SHA-1 and SHA-256**: after you create an upload keystore (step 8). Add both now and again after you create the release keystore.
4. Download `google-services.json` from Project settings → Your apps and place it at **`android/app/google-services.json`**.
   - The file is git-ignored. A template is in `android/app/google-services.json.example`.
   - The Google Services Gradle plugin is applied automatically only when this file exists.
   - **Without this file the app opens on a "Firebase setup pahije" screen with the same steps.** That is expected, not a crash.
5. After adding or changing `google-services.json`, rebuild the app (Android Studio: Stop → Run; hot reload is not enough).

### 2. Enable the Firebase products

- **Authentication → Sign-in method → Phone → Enable.** Email/Google sign-in must stay disabled; the app is OTP-only.
- **Firestore Database → Create database** (production mode). Region `asia-south1` (Mumbai) matches the functions region.
- **Storage → Get started.**
- **Cloud Messaging** is enabled with the project (the app subscribes to `announcements` and `admin_alerts`).
- **Crashlytics** and **Analytics** are collected by the app; Analytics collection starts only after the user opts in inside the app.
- **App Check**: register the Android app with **Play Integrity** (Project settings → App Check → Apps → Android → Play Integrity). For local debug builds, register the debug provider as described in step 7.

**Billing note:** Phone OTP SMS needs the **Blaze** pay-as-you-go plan. Spark (free) has a small monthly SMS quota and is not reliable for production. Set a budget alert in Google Cloud.

### 3. Install the Firebase CLI and log in

```bash
npm install -g firebase-tools
firebase login
firebase use --add        # choose your Firebase project, alias: default
```

### 4. Install function dependencies and deploy backend

From the project root:

```bash
cd functions
npm install
cd ..
firebase deploy --only firestore:rules,firestore:indexes,storage:rules
firebase deploy --only functions
```

Notes:
- Cloud Functions require the **Blaze** plan.
- Rules and functions are already written. Deploy them before you test login or the admin panel.
- If the Firestore console asks for composite indexes, `firestore.indexes.json` already lists them; `firebase deploy --only firestore:indexes` creates them.
- Functions enforce App Check. If App Check is not set up yet, callable requests from the app will be rejected with a permission/App Check error. Set up App Check before testing admin actions.

### 5. Seed demo data (optional but recommended for first run)

`functions/seed.js` uses the Firebase Admin SDK with your user credentials (run `firebase login` first, or set `GOOGLE_APPLICATION_CREDENTIALS`).

```bash
cd functions
npm install
node seed.js --project <your-firebase-project-id>
cd ..
```

It uploads `functions/seed_assets/{hero,tour,villa1,villa2}.png` to Storage, creates 8 sample properties, 2 banners, and the `app_config` document. Read the top of `functions/seed.js` for flags and clean-up notes before running it against production.

### 6. Make yourself admin (one time)

1. Install and open the app, sign in with **+91 8390439957** and the SMS OTP.
2. The app calls the `bootstrapAdmin` Cloud Function automatically **only** for that number. The function verifies the Phone Auth token's `phone_number` and sets the custom claim `admin: true`.
3. Sign out and sign in again (or reopen the app) so the ID token refreshes. The **Admin Panel** tile appears on the Profile screen.
4. Verify in the Firebase console: Authentication → Users → your user should show the `admin` custom claim, or run `firebase functions:log` to see the bootstrap log.

To revoke admin access: use the Admin SDK to set `{ admin: false }` on the user's custom claims (or delete the claim). There is no in-app way to make another user admin.

### 7. App Check debug token for local development

Debug builds use `AndroidDebugProvider` and release builds use `AndroidPlayIntegrityProvider`.

1. Run a debug build once and look for the App Check debug token in the logcat output (tag `FirebaseAppCheck`).
2. In Firebase Console → App Check → Apps → your Android app → Manage debug tokens → **Add debug token**, give it a name, and paste the token.
3. Re-run the app. Callable functions will now accept debug-build requests.

Release builds need Play Integrity: upload the app to Play Console (internal testing is enough) and link the Play Integrity API, or register the release SHA-256 in Firebase so the Play Integrity flow works.

### 8. Create the release keystore and build the Play Store AAB

```bash
keytool -genkey -v -keystore ~/rohit-properties-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Create `android/key.properties` (git-ignored, never commit it):

```properties
storePassword=<your store password>
keyPassword=<your key password>
keyAlias=upload
storeFile=/absolute/path/to/rohit-properties-upload.jks
```

`android/app/build.gradle.kts` reads this file when present and signs release builds with it. Without it, release builds are signed with the debug key (fine for local testing, **not** for Play Store upload).

Add the release SHA-1 and SHA-256 (from `keytool -list -v -keystore ~/rohit-properties-upload.jks -alias upload`) in Firebase Project settings, download a fresh `google-services.json`, then build:

```bash
flutter pub get
flutter build appbundle --release        # build/app/outputs/bundle/release/app-release.aab
flutter build apk --release              # build/app/outputs/flutter-apk/app-release.apk
```

### 9. Play Console publishing checklist

1. Create the app in Play Console with package `com.rohitproperty.pcmcpmc`, category Real Estate, free.
2. **App signing**: enroll in Play App Signing. Use the upload keystore above for uploads; Play re-signs with its app signing key. Add **Play's app signing SHA-1 and SHA-256** (Play Console → Setup → App signing) to Firebase and download a fresh `google-services.json` (or add them to the Play Integrity / Firebase Android app), then rebuild.
3. **Privacy Policy URL**: host the policy text from `lib/features/legal/presentation/legal_screen.dart` (Privacy Policy tab) on a public URL and paste it in Play Console.
4. **Data safety form**: declare Name, Phone number, Photos, Device or other IDs, App interactions; data is encrypted in transit and users can request deletion in-app (Profile → Delete Account) or from the Data Deletion page. Enquiries (leads) are kept as business records; explain this in the form.
5. **Account deletion**: the app has an in-app deletion request (`requestAccountDeletion` callable → `deletion_requests` collection) and a Data Deletion page. If Play asks for a web deletion URL, host one that points users to the app's Data Deletion page or an email/contact route.
6. **Content**: real property photos, no copyrighted images you do not own, correct contact details. The app hides the owner number from customers; Call / WhatsApp links still reach the owner.
7. Upload the AAB to Internal testing first, install via the test link on a real device, and check: OTP login, listing browse, enquiry lead, WhatsApp hand-off, admin panel login for the owner number, broadcast notification.
8. Complete the Data safety, Content rating, Ads (no ads), Target audience, and Store listing sections, then roll out to production.

---

## Smoke test (Firebase emulator)

The app can run against the local Firebase Emulator Suite for end-to-end checks:

```bash
firebase emulators:start
flutter test integration_test/smoke_test.dart --dart-define=USE_FIREBASE_EMULATOR=true
```

The smoke test signs in with the Auth emulator (auto-verify) and writes a property
enquiry to Firestore, then asserts the lead document exists. On an Android
emulator the loopback host is `10.0.2.2`; on desktop/iOS it is `localhost`.

## Run locally with Android Studio

1. Install Flutter 3.50+ (stable) and Android Studio with the Android SDK (Platform 36, Build-Tools 36, JDK 21). Android Gradle Plugin 9.3.1 release lint needs JDK 21; the app code still compiles to Java 17 bytecode.
2. `flutter doctor` should pass for Android tooling.
3. From the project root: `flutter pub get`.
4. Add `android/app/google-services.json` (step 1) and deploy the backend (step 4).
5. Open the project in Android Studio, select an Android device/emulator, and press **Run**.
6. If you change `google-services.json`, do **Stop → Run** again.

Minimum Android version: 6.0 (API 24). Target/compile SDK 36.

## Build from the command line

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --target-platform android-arm64
```

`--target-platform android-arm64` builds one small APK for 64-bit ARM phones (almost every Android phone sold since 2017). Without it, Flutter packs three CPU types into one file (arm64, armeabi-v7a, x86_64), which makes the APK about three times larger. For a Play Store AAB, use `flutter build appbundle --release`; Play delivers only the parts each phone needs.

`android/gradle.properties` is set to a 3 GB Gradle heap with Kotlin compilation inside the Gradle process, which works on 4–8 GB machines and CI agents. On an 8 GB machine you can raise `-Xmx3G` if release builds are slow; on a 4 GB machine lower it to `-Xmx1792m` and close other apps. Without the lowered values the Gradle daemon gets killed during the first build.

## Release APK notes

A prebuilt release APK signed with the **debug key** is placed at `build/app/outputs/flutter-apk/app-release.apk` (24 MB, SHA-256 `73fccd58a0a8fed48ef7b4cc25dc20eaeeaa7f2369c763f88dd9c84ec13d3c75`).

- It is built **without** `android/app/google-services.json`, so it installs and opens but shows the "Firebase setup pahije" screen instead of the app UI. Add the file and rebuild to get the working app.
- It is signed with the Android debug key. Do **not** upload it to the Play Store. Use the signed AAB from step 8.
- It is built with `--target-platform android-arm64`, so the Flutter engine is arm64 only. The APK still contains the small armeabi-v7a and x86_64 libraries shipped by some plugins, which is why the file is 24 MB instead of about 20 MB. Those libraries can be removed with a custom Gradle shrink task if you want a smaller file, but the size reduction is small and risks breaking older or x86 devices.

---

## Security model (owner number rule)

- The owner number lives in `lib/core/constants/app_constants.dart` and is used only to build `tel:` and `whatsapp://` / `https://wa.me` links in `lib/features/contact/application/contact_actions.dart`.
- No customer screen, share text, listing/enquiry message, or preview displays `8390439957`. A test (`test/whatsapp_messages_test.dart`) asserts that shared property text contains no contact number.
- Admin access is checked by `AdminGate` from the `admin` custom claim in the Firebase ID token. Firestore and Storage rules also check `request.auth.token.admin == true` for admin writes. `bootstrapAdmin` only grants the claim when the verified Phone Auth token number is `+918390439957`.
- Customer listing and profile photos are readable only by their owner and admins. Approved listing photos are copied into public property data by the `reviewUserListing` function.

## What has been verified and what has not

Verified in this workspace:
- `flutter analyze` — zero errors, zero warnings (only info-level deprecation notices from Flutter's own `material.dart` import advice).
- `flutter test` — 43 tests pass (formatters, EMI and price break-up, property filter, phone validation, WhatsApp links/messages, CSV escaping and formula-injection neutralisation, widget smoke tests including OTP-only login screen).
- `node --check functions/index.js functions/seed.js` — syntax OK.
- The release APK compiles and is signed with the debug key, but it was built **without** Firebase config, so its runtime UI shows the setup screen.

Not verified (needs Deepak's Firebase project and a real device):
- Real OTP SMS, Firestore/Storage reads and writes, Cloud Functions deployment and callables, App Check / Play Integrity, FCM delivery, Crashlytics reporting, WhatsApp/dialer/Maps launch on a device, and the full admin flow.
- The Flutter app was not run on an emulator or device here (no Android emulator in this environment).

The earlier `preview/` folder is an HTML design mockup in Minglish (`python3 -m http.server 3000 --directory preview`). It is not built by Flutter and is not shipped in the APK.
