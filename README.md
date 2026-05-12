# PlasterPro 🏗️
**Gypsum Wall Plastering Management App**
Cross-platform Flutter app for Android + Web. Built for field use by plastering firms.

---

## Features
- ✅ Project management (Residential / Commercial, Naturoplast / Irania)
- ✅ Room measurement entry with unit conversion (inches / feet / metres → sqft)
- ✅ Auto wall area calculation from L×W×H
- ✅ Editable wall entries (auto-generate or add custom)
- ✅ Deductions (Windows, Doors, Ventilators, Openings)
- ✅ Initial & final budget estimation
- ✅ Excel (.xlsx) export with full room breakdown
- ✅ Offline-first (Hive local storage) with Firebase auto-sync
- ✅ Firebase Auth + Firestore (free tier)
- ✅ Android APK + responsive web (PWA)

---

## Tech Stack
| Layer | Tech |
|-------|------|
| UI / Logic | Flutter 3.x (Dart) |
| State | Provider |
| Local storage | Hive |
| Auth | Firebase Authentication |
| Cloud sync | Cloud Firestore |
| Web hosting | Firebase Hosting (free) |
| Excel export | `excel` package |

---

## Prerequisites

Install these once on your machine:

```bash
# 1. Flutter SDK (includes Dart)
# https://docs.flutter.dev/get-started/install
flutter --version   # Should be 3.x

# 2. Android Studio (for Android SDK & emulator)
# https://developer.android.com/studio

# 3. Node.js (for Firebase CLI)
node --version   # Should be 18+

# 4. Firebase CLI
npm install -g firebase-tools
firebase --version

# 5. FlutterFire CLI (generates firebase_options.dart)
dart pub global activate flutterfire_cli
flutterfire --version
```

---

## ① Firebase Project Setup (One-time)

### A. Create Firebase Project
1. Go to [https://console.firebase.google.com](https://console.firebase.google.com)
2. Click **Add project** → name it `plasterpro` (or any name)
3. Disable Google Analytics (optional for cost savings) → **Create project**

### B. Enable Authentication
1. Left sidebar → **Authentication** → **Get started**
2. **Sign-in method** tab → Enable **Email/Password** → Save

### C. Enable Firestore
1. Left sidebar → **Firestore Database** → **Create database**
2. Choose **Start in production mode** → Select your region → **Enable**
3. After creation, go to **Rules** tab → Paste the content of `firestore.rules` → **Publish**

### D. Register Apps

**Android app:**
1. Project Overview → Click Android icon → Add app
2. Package name: `com.plasterpro.app`
3. Download `google-services.json`
4. **Replace** `android/app/google-services.json` with the downloaded file

**Web app:**
1. Project Overview → Click Web icon (`</>`) → Add app
2. Name it `plasterpro-web` → Register
3. Copy the `firebaseConfig` values — you'll need them below

### E. Generate firebase_options.dart
```bash
cd plaster_app
flutterfire configure
# Select your Firebase project
# Select: android + web (+ ios if needed)
# This REPLACES lib/firebase_options.dart with real credentials
```

---

## ② Running Locally

```bash
# Get packages
flutter pub get

# Regenerate Hive adapters (if you modified models)
flutter pub run build_runner build --delete-conflicting-outputs

# Run on Android device / emulator
flutter run

# Run on Chrome (web)
flutter run -d chrome

# Run on all available devices
flutter run -d all
```

---

## ③ Build Android APK

### Debug APK (for testing — fast)
```bash
flutter build apk --debug
# Output: build/app/outputs/flutter-apk/app-debug.apk
```

### Release APK (for distribution)

**Step 1 — Create signing keystore** (one-time):
```bash
keytool -genkey -v \
  -keystore android/release-keystore.jks \
  -alias plasterprо \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000
```
Enter a strong password when prompted.

**Step 2 — Create key.properties**:
```bash
# Create android/key.properties (DO NOT commit this file)
cat > android/key.properties << 'EOF'
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=plasterpro
storeFile=../release-keystore.jks
EOF
```

**Step 3 — Update android/app/build.gradle** — add before `android {`:
```groovy
def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}
```
And replace `signingConfigs.debug` in the `release` block with:
```groovy
signingConfig signingConfigs.release
```
Add inside `android { ... }`:
```groovy
signingConfigs {
    release {
        keyAlias keystoreProperties['keyAlias']
        keyPassword keystoreProperties['keyPassword']
        storeFile keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
        storePassword keystoreProperties['storePassword']
    }
}
```

**Step 4 — Build release APK**:
```bash
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk

# Or build App Bundle (recommended for Play Store)
flutter build appbundle --release
# Output: build/app/outputs/bundle/release/app-release.aab
```

**Install directly on device via USB**:
```bash
flutter install
# Or:
adb install build/app/outputs/flutter-apk/app-release.apk
```

---

## ④ Deploy Web Version

### A. Build web app
```bash
flutter build web --release
# Output: build/web/
```

### B. Deploy to Firebase Hosting (free)
```bash
# Login to Firebase
firebase login

# Initialize (first time only)
firebase init hosting
# ✔ Use existing project → select your project
# ✔ Public directory: build/web
# ✔ Single-page app: Yes
# ✔ Overwrite index.html: No

# Deploy
firebase deploy --only hosting
# Your app is live at: https://YOUR_PROJECT_ID.web.app
```

### C. (Alternative) Deploy to Netlify (also free)
```bash
# Install Netlify CLI
npm install -g netlify-cli

# Build web
flutter build web --release

# Deploy
netlify deploy --prod --dir=build/web
```

### D. (Alternative) Deploy to GitHub Pages
```bash
# Build with correct base href
flutter build web --release --base-href "/plaster-app/"

# Push build/web to gh-pages branch
cd build/web
git init && git add . && git commit -m "Deploy"
git push -f https://github.com/YOUR_USERNAME/plaster-app.git main:gh-pages
```

---

## ⑤ Firestore Indexes Deployment
```bash
firebase deploy --only firestore:indexes
firebase deploy --only firestore:rules
```

---

## Project Structure

```
plaster_app/
├── lib/
│   ├── main.dart                    # App entry point
│   ├── firebase_options.dart        # ⚠️ Replace with FlutterFire CLI output
│   ├── models/
│   │   ├── project_model.dart       # Project data model + Hive adapter
│   │   ├── room_model.dart          # Room + WallEntry models
│   │   └── deduction_model.dart     # Window/Door deduction model
│   ├── services/
│   │   ├── auth_service.dart        # Firebase Authentication
│   │   ├── firestore_service.dart   # Firestore CRUD (cloud sync)
│   │   ├── local_storage_service.dart # Hive offline storage
│   │   └── excel_export_service.dart  # Excel report generation
│   ├── providers/
│   │   └── project_provider.dart    # State management (Provider)
│   ├── screens/
│   │   ├── auth/
│   │   │   ├── auth_wrapper.dart    # Login/dashboard router
│   │   │   └── login_screen.dart    # Email/password login + register
│   │   ├── projects/
│   │   │   ├── project_list_screen.dart  # Dashboard / project list
│   │   │   └── create_project_screen.dart # Create / edit project
│   │   ├── rooms/
│   │   │   ├── room_list_screen.dart     # Rooms for a project
│   │   │   ├── add_room_screen.dart      # Add room with preview
│   │   │   └── room_detail_screen.dart   # Walls, ceiling, deductions
│   │   ├── deductions/
│   │   │   └── deduction_form.dart       # Add window/door deductions
│   │   └── summary/
│   │       └── project_summary_screen.dart # Full summary + export
│   └── utils/
│       └── app_theme.dart           # Industrial green theme
├── android/
│   ├── app/
│   │   ├── build.gradle             # Android app config
│   │   ├── google-services.json     # ⚠️ Replace with real file
│   │   └── src/main/
│   │       ├── AndroidManifest.xml
│   │       └── res/
│   │           ├── values/styles.xml
│   │           ├── values/colors.xml
│   │           └── xml/file_paths.xml
│   ├── build.gradle                 # Project-level Gradle
│   └── gradle.properties
├── web/
│   ├── index.html                   # Flutter web entry
│   └── manifest.json                # PWA manifest
├── pubspec.yaml                     # Dependencies
├── firebase.json                    # Firebase Hosting config
├── firestore.rules                  # Firestore security rules
├── firestore.indexes.json           # Firestore indexes
└── README.md
```

---

## Calculation Logic

| Measurement | Formula |
|-------------|---------|
| Wall area (auto) | `2 × (Length + Width) × Height` |
| Ceiling area | `Length × Width` |
| Deduction area | `Width × Height × Quantity` |
| Net plaster area | `Wall Area + Ceiling Area − Total Deductions` |
| Estimated budget | `Net Area × Initial Rate per sqft` |
| Final budget | `Net Area × Final Rate per sqft` |

**Unit conversion to feet:**
- Inches → feet: `÷ 12`
- Metres → feet: `× 3.28084`

---

## Firebase Free Tier Limits (Spark Plan)
| Resource | Free limit | Typical usage |
|----------|-----------|---------------|
| Firestore reads | 50,000 / day | ~500 projects viewed |
| Firestore writes | 20,000 / day | ~200 projects saved |
| Firestore deletes | 20,000 / day | Low |
| Storage | 1 GB | Minimal (text only) |
| Auth users | Unlimited | ✅ |
| Hosting | 10 GB / month | ✅ |

**Design choices to stay within free tier:**
- One-time fetch instead of real-time listeners
- Batch writes when syncing multiple items
- Offline-first: Firestore only called on explicit sync or app open

---

## Troubleshooting

**`google-services.json not found`**
→ Download from Firebase Console → paste into `android/app/`

**`firebase_options.dart has placeholder values`**
→ Run `flutterfire configure` to generate real credentials

**`MissingPluginException` on web**
→ Some plugins (like `share_plus`) have limited web support. Excel export on web uses browser download instead.

**`Hive adapter not registered`**
→ Run `flutter pub run build_runner build --delete-conflicting-outputs`

**Build fails with `minSdkVersion` error**
→ Check `android/app/build.gradle` — ensure `minSdkVersion 21`

---

## Cost Summary
| Service | Cost |
|---------|------|
| Firebase Auth | Free |
| Firestore (Spark) | Free |
| Firebase Hosting | Free |
| Flutter / Dart | Free |
| All dependencies | Free / open-source |
| **Total** | **₹0 / month** |

---

*Built with Flutter. Designed for plastering professionals.*
