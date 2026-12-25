# VoltRun ⚡

**VoltRun** is an offline-first **Flutter** running & endurance tracker designed as a high-craft **Pro/Premium** mobile experience—featuring Strava-inspired 5-tab navigation, micro-animations, interactive route maps, synced multi-metric charts, live GPS recording, and full GPX/TCX import & export—rebranded in **Electric Lime / Volt** with a custom **180°-rotated twin-chevron `V` mark**.

---

## Branding & Visual Direction

- **Name:** `VoltRun`
- **Logo Mark:** Inverted twin-chevron `V` (`assets/branding/voltrun_logo.svg`) — sharp downward-pointing Electric Volt (`#C8FF00`) primary chevron with a shaded lime counter-facet (`#6FD600`) on Carbon (`#0D0F12`).
- **Color Modes:**
  - **Volt Carbon Dark (Default):** High-contrast obsidian surface (`#0B0D10` / `#14171D`) with Electric Volt (`#C8FF00`) accents.
  - **Crisp Volt Light:** Clean daylight theme toggleable from **Settings → Theme**.
- **Typography:** Tabular numerals (`FontFeature.tabularFigures()`) across all live timers, pace splits, distances, and heart-rate readouts.

---

## Features Included (Pro Unlocked)

### 1. Home Feed & Social
- `Following` / `You` / `Clubs` feed filters with weekly Pro snapshot strip.
- Swipeable **Map + Pro Snapshot** carousel on activity cards.
- Animated **Kudos button** with spring bounce, 8-particle Electric Volt burst, haptic feedback, and odometer counter.
- Comments drawer persisted locally, Share Studio (3 card templates + `share_plus` summary/GPX export).
- Quick Actions sheet (`+`): **Record Live**, **Import GPX/TCX**, **Log Manual Activity**.
- Global search (Activities, Segments, Clubs) and Notifications inbox.

### 2. Deep Activity Analysis (`ActivityDetailScreen`)
- Interactive `flutter_map` route with color modes: **Volt**, **Pace**, **Heart Rate**, **Elevation**.
- **Animated Flyby Playback** (`Play/Pause`, `1x / 2x / 5x / 10x`, progress scrubber).
- **12-metric Pro Overview Grid** including **Grade-Adjusted Pace (GAP — Minetti curve)**, **Relative Effort**, Cadence, Stride Length, Calories, and Perceived Exertion.
- **Touch-Synced Multi-Metric Chart** (Elevation, Pace, GAP, HR) that moves the live marker on the map as you scrub.
- Horizontal bar **Kilometer Splits** table, **5-Zone HR & Pace** distributions, matched **Segments**, and **Matched Runs** trend comparison.

### 3. Maps, Heatmaps, Route Builder & Segments
- CartoDB Dark / Voyager Light / OpenTopoMap tile layers over a custom vector topo-grid fallback.
- **Global Heatmap**, **Personal Heatmap**, and **Segments Overlay** toggles.
- **Route Builder:** Tap map to place waypoints, live Haversine distance & elevation profile, Undo / Out-and-Back Loop / Clear, Save Route, Export `.gpx`, or **Run This** (ghost route overlay in Recorder).
- **Segment Leaderboards:** KOM/QOM crowns + Pro filters (`Overall`, `Following`, `My Results`, `Club`, `Age 25–34`, `This Year`).

### 4. Live GPS Recorder & GPX/TCX Import
- Real `Geolocator` GPS tracking stream with **built-in GBK Senayan Demo GPS Simulator** (`1x / 5x / 15x`) for indoor testing.
- Ghost route overlay when running a saved route, pulsing Electric Volt **START** button, Pause / **LAP** Split toast / Resume / Finish.
- Post-run **Save Activity** screen with exertion slider, gear selector (auto-updates shoe mileage), visibility, and **Privacy Zone** start/end masking.
- **Real `.gpx` 1.1 & `.tcx` parser** (`xml` package) + 1-tap **Sample GBK Tempo 5K GPX** importer + `.gpx` exporter.

### 5. Groups, Challenges & Clubs
- `Active` / `Challenges` / `Clubs` tabs with live progress calculated automatically from your recorded/imported runs.
- Trophy unlocks, join/leave challenges & clubs, **Create Club** dialog, and sortable **Weekly Club Leaderboards** (Distance / Pace / Elevation).

### 6. You — Pro Training Hub
- **Progress:** 12-week bar chart (`Dist` / `Time` / `Elev`), **Fitness & Freshness** (`CTL` 42d EMA, `ATL` 7d EMA, `TSB` Form) interactive chart, Weekly Relative Effort card, **Training Log** proportional bubble calendar, **Pro Goals** progress rings, and **Best Efforts / Personal Records** (`400m` to `Half Marathon`).
- **Activities:** Searchable & filterable personal log with GPX import and manual entry.
- **Profile & Settings:** Edit Profile, Trophy Case, YTD & All-Time stats, **Gear Tracker** (mileage bars + `>80%` wear warnings), Dark/Light/Auto theme, Metric/Imperial (`km`/`mi`), **Privacy Zones** manager, Max HR / Threshold Pace tuning, JSON full backup export, and Demo Reset.

---

## Architecture & Offline-First Persistence

- **State:** `VoltRunState` (`ChangeNotifier`) exposed via `VoltRunScope` (`InheritedNotifier`).
- **Database:** `sqflite` (`voltrun.db`) on Android/iOS/macOS with conditional fallback to `SharedPreferences`/in-memory storage on Web and Linux test hosts.
- **Preloaded Seed Data:** Realistic Indonesian runner dataset (GBK Senayan, CFD Sudirman–Thamrin, Monas, Kebun Raya Bogor, Lembang Bandung, Sanur Bali) — 14 activities, 6 segments, 5 routes, 4 clubs, 5 challenges, 3 shoes, 3 goals, and 6 notifications.

```text
lib/
├── main.dart
├── data/          # SQLite + Web/Memory storage, conditional factory, Indonesian SeedData
├── models/        # Activity, Athlete, Route, Segment, Social, Analytics models
├── services/      # AnalyticsEngine, GpxTcxService, LocationService, Formatters
├── state/         # VoltRunState ChangeNotifier
├── theme/         # Volt Carbon Dark & Crisp Volt Light palettes, Material 3 themes
├── widgets/       # VoltRunLogo, KudosButton, RouteMapWidget, SyncedChart, FitnessChart, TrainingLogGrid, ShareStudio
└── screens/       # Splash, Auth, MainShell, Home, Activity, Maps, Record, Groups, You
test/
├── analytics_engine_test.dart
├── gpx_tcx_service_test.dart
└── app_widget_test.dart
```

---

## Getting Started

### Prerequisites
- Flutter SDK `>= 3.47` (tested on **Flutter 3.50.0 / Dart 3.14.0**)
- Android SDK (API 23+ minSdk, API 35/36 compileSdk) or Xcode for iOS

### Run Locally
```bash
flutter pub get
flutter run
```

### Run Verification
```bash
flutter analyze
flutter test
```

### Build Release Artifacts
```bash
# Android APK
flutter build apk --release
# Output: build/app/outputs/flutter-apk/app-release.apk

# Web preview
flutter build web --release
```

> **Note:** Automated direct sync to third-party servers (Garmin Connect / Wahoo / Apple Health) requires vendor partner API credentials. VoltRun provides full standalone **GPX/TCX import & export** plus live GPS recording so all watch/device files work offline out of the box.
