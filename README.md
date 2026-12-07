# Schulte Focus

**Schulte Focus** is a Flutter brain-training game designed to sharpen attention, visual scanning speed, and peripheral vision through classic and dynamic Schulte tables.

---

## Key Features

### 4 Interactive Game Modes (60fps Motion)
All modes support both **Numbers (`123`)** and **Letters (`ABC`)**, with strict time limits and per-tap reaction timing:
- **Classic Grid:** Traditional `3×3` to `7×7` Schulte grid where remaining cells shuffle after each correct tap.
- **Concentric Rotating Circles:** Digits are distributed across concentric orbital rings—smaller inner rings hold fewer digits while outer rings hold progressively more—rotating continuously around a central focus anchor (with alternating CW/CCW ring directions on higher levels).
- **Moving Train:** Numbered carriages move continuously along a closed railway loop. Tapping the target carriage removes it and smoothly glides trailing carriages forward to close the gap without stopping.
- **Floating Digits:** Digits drift across the arena at a constant fixed speed with wall reflections and overlap-free elastic collisions so every target stays readable and tappable.

### 50-Level Progressive Campaign & Best Time Tracking
- **50 Interleaved Levels:** Spans 5 difficulty tiers (Foundation → Mastery), rotating across all 4 modes with increasing cell counts, faster motion speeds, and distractor rotations from Level 12+.
- **Strict Time Limits & Star Rating:** Every level enforces a calibrated countdown timer (`0–3` stars based on speed and accuracy).
- **Per-Level Best Time:** Stores and displays each level's fastest clearing time on the Levels grid, Home continue card, and post-game Result dialog (with a `NEW BEST!` badge when beaten).
- **Quick Play Modes:** Jump directly into any of the 4 modes from the Home screen.

### Analytics, Offline-First Sync & Account Management
- **Performance Reports:** Tracks Best Time, Average Time, Total Sessions, Total Play Time, Average Reaction Speed per tap, 7D/30D Daily Play Time bar charts, and per-mode (`Classic`, `Circles`, `Train`, `Floating`) completion progress line charts using `fl_chart`.
- **Offline-First Persistence:** Saves settings, level progress, and sessions locally in **Hive** and syncs automatically to **Cloud Firestore** (with a pending-sync queue for offline play).
- **Authentication & Privacy:** Email/Password sign-up/login, Google Sign-In, password reset, Privacy Policy screen, and full 5-step in-app account deletion (Firestore data + local Hive caches + Firebase Auth user).
- **Accessibility & Streaks:** Daily streak tracker, haptic feedback toggle, color cells toggle, and high-contrast colorblind palette.

---

## Tech Stack

- **Framework:** Flutter (Dart SDK `^3.5.0`)
- **State Management:** `flutter_bloc` (BLoC & Cubit) + `equatable`
- **Architecture & DI:** Clean Architecture (`presentation` / `domain` / `data`), `get_it`, `fpdart`
- **Navigation:** `go_router` (`StatefulShellRoute.indexedStack`)
- **Backend & Telemetry:** Firebase Auth, Google Sign-In, Cloud Firestore, Firebase Crashlytics
- **Local Storage:** `hive` & `hive_flutter`
- **UI & Charts:** Material 3 Midnight Navy Dark Theme, `fl_chart`, `flutter_animate`, `google_fonts`

---

## Project Structure

```text
lib/
├── core/
│   ├── constants/        # App colors, Hive box names, maxLevel (50)
│   ├── di/               # GetIt service locator setup
│   ├── errors/           # Exceptions & Failures
│   ├── observer/         # AppBlocObserver
│   ├── router/           # GoRouter routes & floating pill 4-tab shell
│   ├── theme/            # Material 3 dark theme
│   └── utils/            # Haptic & sound feedback helper
└── features/
    ├── auth/             # Splash, Login, SignUp, Privacy Policy, Firebase Auth
    ├── home/             # Dashboard, Streak pill, Continue Level, Quick Play
    ├── game/             # GameBloc, TableGeneratorService, 4 board renderers
    ├── levels/           # 50-level AdaptiveDifficultyService, Hive progress, LevelsPage
    ├── reports/          # Offline-first Firestore sync, KPI metrics, fl_chart UI
    └── settings/         # AppSettings, streak calculation, SettingsPage
```

---

## Getting Started

### Prerequisites
- Flutter SDK (`>= 3.24` / Dart `^3.5.0`)
- Firebase Android config placed at `android/app/google-services.json` (gitignored; loaded automatically by `Firebase.initializeApp()`, or pass `--dart-define=FIREBASE_ANDROID_API_KEY=...` in CI)

### Install & Run
```bash
flutter pub get
flutter run
```

### Static Analysis & Tests
```bash
flutter analyze
flutter test
```
