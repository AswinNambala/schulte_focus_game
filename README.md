# Schulte Focus

A Flutter brain-training game to improve focus, visual scanning speed, and peripheral vision across **50 progressive levels** and **4 interactive modes**.

## Download Android APK

[![Download APK](https://img.shields.io/badge/Download_APK-v1.0.0_(56_MB)-06B6D4?style=for-the-badge&logo=android&logoColor=white)](releases/schulte_focus_v1.0.0.apk?raw=true)

> **[Click here for direct APK download (`schulte_focus_v1.0.0.apk`)](releases/schulte_focus_v1.0.0.apk?raw=true)**
>
> *Enable "Install from unknown sources" on Android to install the APK directly.*

---

## Screenshots

### App Screens
| Home Dashboard | Training Levels (1–50) | Performance & Analytics | Profile & Settings |
| :---: | :---: | :---: | :---: |
| <img src="store/screenshots/Dashboard.jpeg" width="190" alt="Home Dashboard" /> | <img src="store/screenshots/Training-levels.jpeg" width="190" alt="Training Levels" /> | <img src="store/screenshots/performance.jpeg" width="190" alt="Performance & Analytics" /> | <img src="store/screenshots/profile-setting.jpeg" width="190" alt="Profile & Settings" /> |

### 4 Gameplay Modes
| Classic 123 / ABC | Rotating Circles | Moving Train | Floating Digits |
| :---: | :---: | :---: | :---: |
| <img src="store/screenshots/classic-123.jpeg" width="190" alt="Classic 123" /> | <img src="store/screenshots/rotating-circle.jpeg" width="190" alt="Rotating Circles" /> | <img src="store/screenshots/moving-train.jpeg" width="190" alt="Moving Train" /> | <img src="store/screenshots/floating-digits.jpeg" width="190" alt="Floating Digits" /> |

---

## Features

- **4 Game Modes (123 & ABC):**
  - **Classic Grid** (`3×3`–`7×7`) with post-tap shuffle, green check feedback, and Hint highlight.
  - **Rotating Circles** with alternating clockwise / anti-clockwise concentric rings and live speed control.
  - **Moving Train** with alternating horizontal lanes, smooth gap-closing on tap, and live speed control.
  - **Floating Digits** with constant-speed bubbles, starfield trails, and overlap-free bounces.
- **50 Interleaved Levels:** Strict time limits, `0–3` star ratings, and per-level **Best Time** tracking.
- **Analytics & Offline Sync:** Reaction speed per tap, 7D/30D charts, per-mode progress, local **Hive** cache, and automatic **Cloud Firestore** sync.
- **Auth & Accessibility:** Email/Google Sign-In with profile avatar, daily streaks, sound/haptics, colorblind palette, and in-app account deletion.

---

## Tech Stack

`Flutter` · `flutter_bloc` · `go_router` · `get_it` · `Hive` · `Firebase Auth / Firestore / Crashlytics` · `fl_chart`

---

## Quick Start

1. Place your Firebase Android config at `android/app/google-services.json` (gitignored; or pass `--dart-define=FIREBASE_ANDROID_API_KEY=...`).
2. Install dependencies & run:
   ```bash
   flutter pub get
   flutter run
   ```
3. Verify code & tests:
   ```bash
   flutter analyze
   flutter test
   ```
