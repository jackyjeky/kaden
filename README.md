<p align="center">
  <img src="assets/icon/kaden_icon.png" width="112" alt="Kaden logo: faceted electric orange forward double chevron on deep charcoal">
</p>

# Kaden

**100% free, open-source, offline-first running tracker with unlocked Pro analytics** — no subscriptions, no accounts, no cloud servers, and zero paid API keys.

Built with **Flutter**, **Riverpod 3**, **SQLite**, **OpenStreetMap**, and **fl_chart** for runners who want Strava-grade outdoor readability, muscle memory, and deep training metrics that belong strictly on their own device.

**⬇️ [Download the latest APK](https://github.com/jackyjeky/voltrun/releases/latest)** · [CI Artifacts](https://github.com/jackyjeky/voltrun/actions/workflows/flutter_ci.yml)

[![Kaden CI & Release](https://github.com/jackyjeky/voltrun/actions/workflows/flutter_ci.yml/badge.svg)](https://github.com/jackyjeky/voltrun/actions/workflows/flutter_ci.yml)
[![Latest release](https://img.shields.io/github/v/release/jackyjeky/voltrun?label=release)](https://github.com/jackyjeky/voltrun/releases)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)
![Platform](https://img.shields.io/badge/Android-API%2023%2B-3DDC84?logo=android&logoColor=white)
![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)

---

## Core principles

- **Fully offline.** Activities, GPS trackpoints, splits, shoes, routes, and crash-recovery drafts live locally inside SQLite (`kaden.db`).
- **Zero subscriptions or locked Pro stats.** Grade Adjusted Pace (GAP), Personal Heatmap, Fitness & Freshness (CTL/ATL/TSB), PR detection, and Share Cards are unlocked for everyone.
- **Zero API keys or tracking.** Free OpenStreetMap & OpenTopoMap tiles (`userAgentPackageName: com.kaden.app`) with no Google Maps SDK, no Mapbox, and no Firebase.
- **Portable data.** Round-trip `.gpx` 1.1 import/export for activities & routes plus full local JSON backup and restore.

## Features

- **Feed:** Full-width flat activity cards (`#1C1C20` / `#2C2C32` hairline surfaces, `#FC4C02` Electric Orange accent), tabular 3-column metrics (`Distance | Avg Pace | Time`), edge-to-edge route mini-maps, shoe & PR badges, and quick filter chips (`All`, `Runs`, `Trails`, `PRs`).
- **Maps (Personal Heatmap & GPX Routes):** Full-screen `flutter_map` with floating pill toggles for glowing `#FC4C02` Personal Heatmap overlays across all local runs, saved GPX route previews, `.gpx` import, and one-tap **Navigate** breadcrumb loading.
- **Record (Outdoor Live GPS Cockpit):** High-contrast cockpit with live route map, GPS accuracy pill, oversized tabular **Moving Time**, **Distance**, **Current/Avg Pace**, **Elevation**, manual **Lap**, **Auto-Pause**, optional `flutter_tts` per-km audio cues, **Indoor Sim** mode, Android foreground location service (`flutter_foreground_task`) with 10-second crash-recovery auto-save drafts, and a **900ms hold-to-finish Stop ring**.
- **Activity Detail ("Pro" View):** Pace-color-coded interactive map, 3×2 tabular telemetry grid (including Minetti **Grade Adjusted Pace**), proportional horizontal per-km **Splits** bars (fastest highlighted in `#FC4C02`), smooth filled `fl_chart` **Elevation Profile** and inverted **Pace Curve** with touch tooltips, `.gpx` export, and high-res **Share Card** PNG exporter (**Dark Card** & **Transparent Sticker** modes).
- **You (Progress & Gear):** Segmented `Weekly`/`Monthly`/`Yearly` `fl_chart` distance bar chart, Training Calendar dot view, automatic Personal Records (`400m`, `1K`, `5K`, `10K`, `Half Marathon`, `Marathon`), local Relative Effort & Fitness/Freshness (CTL/ATL/TSB) curves, and **Shoe Mileage Tracker** with >= 90% retirement alerts.
- **First-launch preview:** Built-in **Load Sample Run** button in Settings populates realistic street-hugging runs, routes, personal segments, and shoes immediately.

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

| Feed | Maps (Heatmap) | Record Cockpit | Activity Detail | You (Progress) |
| :---: | :---: | :---: | :---: | :---: |
| *Pending capture* | *Pending capture* | *Pending capture* | *Pending capture* | *Pending capture* |

## Architecture & tech stack

```text
lib/
├── core/
│   ├── theme/       # KadenColors, KadenTypography (tabular numerals), KadenTheme
│   ├── models/      # Activity, TrackPoint, Split, Shoe, SavedRoute, Settings
│   ├── services/    # GpsFilter, AnalyticsEngine, GpxService, AudioCueService, ForegroundTracker
│   ├── database/    # SqliteKadenDatabase (kaden.db), InMemoryKadenRepository, SampleDataFactory
│   ├── providers/   # Riverpod 3 Notifier & derived analytics providers
│   └── widgets/     # StatBlock, KadenMapView, ActivityCard, SplitBarRow, KadenBottomNav, ShareCardWidget
└── features/
    ├── shell/       # 4-tab shell + crash-recovery banner
    ├── feed/        # Activity feed, filter chips, empty state
    ├── maps/        # Personal heatmap & GPX route loader
    ├── record/      # RecordController & outdoor GPS cockpit
    ├── activity_detail/ # Pace map, 3x2 grid, splits, fl_chart profiles, Share Card
    └── you/         # Progress chart, calendar, PRs, CTL/ATL/TSB, shoes, SettingsSheet
```

**Stack:** Flutter 3 · Dart 3.14 · `flutter_riverpod` 3.5 · `sqflite` · `flutter_map` + `latlong2` · `geolocator` · `flutter_foreground_task` · `fl_chart` · `xml` · `file_picker` · `share_plus` · `flutter_tts` · `intl`.

## Build from source

```bash
git clone https://github.com/jackyjeky/voltrun.git
cd voltrun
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
