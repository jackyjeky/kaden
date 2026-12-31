# Changelog

All notable changes to **Kaden** will be documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [2.3.0] - 2026-12-31

### Changed
- Design system realigned to Strava's design language
  (design-md/fitness/strava/DESIGN.md): color tokens (Strava Orange
  #FC4C02 as the only accent, coal dark canvas #0F0F0F, warm/cool gray
  surfaces, Strava ink text tokens), typography hierarchy per Strava
  (hero stat 44pt/Black, stat number 17pt/Bold, stat label 11pt/
  Semibold, body 15pt/Regular), Hanken Grotesk font substitution
  (closest open match to Boathouse), radius scale (flat cards,
  pill 500pt, soft 8pt for inputs/CTAs), frosted bottom nav replaced
  by a flat bottom bar.

## [2.2.0] - 2026-12-31

### Fixed
- Update checker: the GitHub release fetch now times out the response body
  (was connect/headers only, so a stalled read left manual checks spinning),
  and the installed version comes from PackageInfo instead of a hardcoded
  fallback that could mask every update (#1).

### Changed
- UI surfaces, shapes and typography aligned to BitChord's design tokens
  (surface ladder, 20dp cards, frosted bottom nav) (#1).

### Added
- CI now also compiles the iOS target on a macOS runner
  (`flutter build ios --simulator --no-codesign`), so iOS breakage is caught
  without a physical device (#2).

## [2.1.2] - 2026-12-25

### Removed
- Sample-data factory and the "Load Sample Run" empty-state button.

## [2.1.1] - 2026-12-25

### Fixed
- Map tiles: watermarked CARTO basemap replaced with free Esri World
  Dark Gray / Street / Topo tiles; GPS status pill text truncation fixed.

## [2.1.0] - 2026-12-25

### Added
- Native in-app GitHub Releases updater (check, download with progress,
  install via FileProvider); repository references renamed to `kaden`.

## [2.0.0] - 2026-12-25

### Added
- Real live GPS with hardened camera snap and last-known handling, dark
  map redesign toward a modern Strava-like aesthetic, Kaden launcher icon,
  in-app mark and README logo.

## [1.0.0] - 2026-12-25

### Added
- Ground-up rebrand and overhaul into **Kaden**, a 100% free, open-source, offline-first running tracker built in Flutter + Riverpod 3.
- Strict dark-first design system (`#121214` charcoal scaffold, `#1C1C20` flat cards, `#2C2C32` hairline borders, `#FC4C02` Electric Orange accent, `#FF7A33` Warm Coral highlights) with Light Mode toggle and mandatory `FontFeature.tabularFigures()` for every metric.
- Normalized local SQLite database (`kaden.db`) storing activities, GPS trackpoints, splits, running shoes, saved GPX routes, personal segments, and crash-recovery draft sessions.
- Background GPS tracking engine via `geolocator` + `flutter_foreground_task` with accuracy/spike/jitter filtering, auto-pause moving-time detection, periodic 10-second auto-save drafts, optional per-km `flutter_tts` audio cues, and Indoor Sim mode.
- **Feed** tab with quick filter chips (`All`, `Runs`, `Trails`, `PRs`), tabular activity cards, route mini-maps, and one-tap `"Load Sample Run"` empty state.
- **Maps** tab featuring Personal Heatmap glowing `#FC4C02` overlays, saved GPX route preview, `.gpx` file import, and breadcrumb navigation loader.
- **Record** outdoor cockpit with live map, oversized moving time hero, tabular pace/distance/elevation telemetry, manual Lap control, and 900ms hold-to-finish Stop ring.
- **Activity Detail** Pro view with pace-color-coded map, 3×2 telemetry grid (Distance, Moving Time, Avg Pace, Minetti **GAP**, Elev Gain, Max Pace/Calories), horizontal per-km Split bar rows, interactive `fl_chart` Elevation Profile & inverted Pace Curve, GPX export, and high-res **Share Card** PNG exporter (**Dark Card** + **Transparent Sticker**).
- **You** tab with segmented `Weekly`/`Monthly`/`Yearly` `fl_chart` distance bar chart, Training Calendar dot view, automatic Personal Records (`400m` to `Marathon`), local Relative Effort & Fitness/Freshness (CTL/ATL/TSB) curves, and Running Shoe mileage tracker with >=90% retirement alerts.
- Full GPX 1.1 import/export round-trip and local JSON backup/restore portability.
- Automated unit tests (`gps_filter_test`, `analytics_engine_test`, `gpx_and_backup_test`, `edge_cases_test`) and `360×780` Dark/Light Widget QA suite (`kaden_qa_test`).
- GitHub Actions CI/CD workflow (`.github/workflows/flutter_ci.yml`) building universal and tag-based split-per-ABI APKs with SHA-256 checksums.
