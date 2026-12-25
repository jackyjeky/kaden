<p align="center">
  <img src="assets/icon/kaden_icon.png" width="112" alt="Kaden logo: faceted electric orange forward double chevron on deep charcoal">
</p>

# Kaden

**100% free, open-source, offline-first running tracker with unlocked Pro analytics** — no subscriptions, no accounts, no cloud servers, and zero paid API keys.

Built with **Flutter**, **Riverpod 3**, **SQLite**, **OpenStreetMap**, and **fl_chart** for runners who want Strava-grade outdoor readability, muscle memory, and deep training metrics that belong strictly on their own device.

**⬇️ [Download the latest APK](https://github.com/jackyjeky/kaden/releases/latest)** · [CI Artifacts](https://github.com/jackyjeky/kaden/actions/workflows/flutter_ci.yml)

[![Kaden CI & Release](https://github.com/jackyjeky/kaden/actions/workflows/flutter_ci.yml/badge.svg)](https://github.com/jackyjeky/kaden/actions/workflows/flutter_ci.yml)
[![Latest release](https://img.shields.io/github/v/release/jackyjeky/kaden?label=release)](https://github.com/jackyjeky/kaden/releases)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)
![Platform](https://img.shields.io/badge/Android-API%2023%2B-3DDC84?logo=android&logoColor=white)
![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)

---

## Core principles

- **Fully offline.** Activities, GPS trackpoints, splits, shoes, routes, and crash-recovery drafts live locally inside SQLite (`kaden.db`).
- **Zero subscriptions or locked Pro stats.** Grade Adjusted Pace (GAP), Personal Heatmap, Fitness & Freshness (CTL/ATL/TSB), PR detection, and Share Cards are unlocked for everyone.
- **Zero API keys or tracking.** Free Esri World Dark Gray (Base + Reference labels), World Street, and World Topo raster tiles (`userAgentPackageName: com.kaden.app`) with dark fallback tiles, zero watermarks, zero `ColorFilter` hacks, no Google Maps SDK, no Mapbox, and no Firebase.
- **Portable data.** Round-trip `.gpx` 1.1 import/export for activities & routes plus full local JSON backup and restore.

## Features

- **Home (Activity Feed & Streak):** Pure OLED black feed (`#000000` scaffold, `#161618` cards, `#2A2A2E` hairline borders, `#FC4C02` Electric Orange accent), local **Your streak** week counter with 7-day strip, free local **Year In Sport** recap modal, activity cards with label-on-top tabular 3-column metrics (`Distance | Pace | Time`), and edge-to-edge Esri World Dark Gray route previews.
- **Maps (Live GPS Explorer & Heatmap):** Full-screen `flutter_map` centered on your real GPS blue dot, floating search & sport dropdown bar, `Routes` / `Heatmap` / `Length` / `Elevation` / `Surface` filter pills, Dark/Light/Terrain map style switcher, GPS recenter button, `+ Import GPX` pill, and floating route preview card with one-tap follow navigation.
- **Workout Hub & Live GPS Cockpit:** Modern **Workout** launcher with **Run**, **Trail Run**, **More sports** (`Walk`, `Hike`, `Interval Run`), and free **Structured Interval Workouts** with guided audio cues. Launching opens the full-screen OLED cockpit with immediate real GPS activation (`geolocator` `AndroidSettings` + `getLastKnownPosition`), truthful GPS lock pill, permission/settings action banner, oversized tabular **Moving Time**, **Distance**, **Current/Avg Pace**, **Elevation**, **Lap**, **Auto-Pause**, `flutter_tts` audio cues, **Indoor Sim** toggle, foreground service (`flutter_foreground_task`) with 10-second crash-recovery drafts, and a **900ms hold-to-finish Stop ring**.
- **Activity Detail ("Pro" View):** Pace-color-coded interactive map, 3×2 tabular telemetry grid (including Minetti **Grade Adjusted Pace**), proportional horizontal per-km **Splits** bars (fastest highlighted in `#FC4C02`), smooth filled `fl_chart` **Elevation Profile** and inverted **Pace Curve** with touch tooltips, `.gpx` export, and high-res **Share Card** PNG exporter (**Dark Card** & **Transparent Sticker** modes).
- **You (Athlete Profile & Pro Progress):** Editable local athlete profile header (`Edit profile` / `Share profile`), **Year In Sport** banner, 4 sub-tabs (**Progress** with `This week` stats & `Past 12 weeks` `fl_chart` line chart, **Activities**, **Gallery**, **More**), plus full unlocked **Pro Analytics** (`Weekly`/`Monthly`/`Yearly` bars, Training Calendar, Personal Records, CTL/ATL/TSB Fitness & Freshness, and **Shoe Mileage Tracker** with >= 90% retirement alerts).
- **First-launch preview:** Built-in **Load Sample Run** button in Settings populates realistic street-hugging runs, routes, personal segments, and shoes immediately.
- **In-App Updates:** Automatic daily check (silent when offline) plus manual **Check for Updates** in Settings — fetches GitHub Releases, picks the best ABI-matched APK (`arm64-v8a`, `armeabi-v7a`, `x86_64`, or `universal`), downloads inside the app with live progress, and launches the native Android installer via `FileProvider`.

## Download & installation

| Channel | What you get | Use it when |
|---|---|---|
| **GitHub Releases (`v*` tags)** | Split-per-ABI (`arm64-v8a`, `armeabi-v7a`, `x86_64`) + Universal APKs and `SHA256SUMS.txt` | Daily use (pick `arm64-v8a` for modern phones) |
| **GitHub Actions Artifacts** | `Kaden-dev-<sha>-universal.apk` built on every push to `main` | Testing the latest commit |

**Requirements:** Android 6.0+ (`minSdk = 23`). On Android 13/14+, grant **Location ("Allow all the time")** and **Notifications** so background GPS tracking stays alive when the screen locks.

**Verify a release download:**

```bash
sha256sum -c SHA256SUMS.txt
```

## Screenshots

> Real device captures can be placed under `docs/screenshots/` and linked below.

| Home | Maps (Heatmap) | Workout & Cockpit | Activity Detail | You (Progress) |
| :---: | :---: | :---: | :---: | :---: |
| *Pending capture* | *Pending capture* | *Pending capture* | *Pending capture* | *Pending capture* |

## Architecture & tech stack

```text
lib/
├── core/
│   ├── theme/       # KadenColors (OLED #000000), KadenTypography (tabular numerals), KadenTheme
│   ├── models/      # Activity, TrackPoint, Split, Shoe, SavedRoute, IntervalWorkout, Settings
│   ├── services/    # GpsService, GpsFilter, AnalyticsEngine, GpxService, AppUpdateService, AudioCueService, ForegroundTracker
│   ├── database/    # SqliteKadenDatabase (kaden.db), InMemoryKadenRepository, SampleDataFactory
│   ├── providers/   # Riverpod 3 Notifier, locationProvider, appUpdateProvider & derived analytics providers
│   └── widgets/     # StatBlock, KadenMapView, GpsStatusWidgets, AppUpdateSheet, YearInSportSheet, ActivityCard, SplitBarRow, KadenBottomNav, ShareCardWidget
└── features/
    ├── shell/       # 4-tab shell (Home, Maps, Workout, You) + recovery & update banners
    ├── feed/        # Home feed, streak section, Year In Sport banner, empty state
    ├── maps/        # Live GPS explorer, personal heatmap, filters & GPX route preview
    ├── record/      # WorkoutHubScreen, RecordController & full-screen live GPS cockpit
    ├── activity_detail/ # Pace map, 3x2 grid, splits, fl_chart profiles, Share Card
    └── you/         # Athlete profile, 12-week Progress chart, Gallery, Pro Analytics, SettingsSheet
```

**Stack:** Flutter 3 · Dart 3.14 · `flutter_riverpod` 3.5 · `sqflite` · `flutter_map` + `latlong2` · `geolocator` · `flutter_foreground_task` · `fl_chart` · `xml` · `file_picker` · `share_plus` · `flutter_tts` · `intl`.

## Build from source

```bash
git clone https://github.com/jackyjeky/kaden.git
cd kaden
flutter pub get
flutter analyze
flutter test
flutter build apk --debug
```

### Generate custom app icons

Drop your `1024×1024` icon at `assets/icon/kaden_icon.png`, then run:

```bash
dart run flutter_launcher_icons
```

## Privacy & security

Everything is stored offline on your device (`allow` backups only via manual user JSON export). See [SECURITY.md](SECURITY.md) for details.

## Contributing

Bug reports, ideas, and pull requests are welcome: [CONTRIBUTING.md](CONTRIBUTING.md) · [CHANGELOG.md](CHANGELOG.md).

## License

[MIT](LICENSE) © 2026 jackyjeky
