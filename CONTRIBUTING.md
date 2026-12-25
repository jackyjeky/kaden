# Contributing to Kaden

Thank you for helping keep **Kaden** fast, private, and free for runners everywhere.

## Development Setup

1. Install **Flutter stable** (Dart 3.14+) and **Java 17**.
2. Fetch dependencies:
   ```bash
   flutter pub get
   ```
3. Run static analysis and the full test suite before opening a PR:
   ```bash
   flutter analyze
   flutter test
   ```

## Design & Architecture Principles

- **Offline-first & zero-cost:** Do not introduce Firebase, cloud authentication, telemetry SDKs, or paid map API keys.
- **Feature-first layout:** Keep shared theme tokens, database logic, services, providers, and UI primitives inside `lib/core/`; keep screens and feature controllers inside `lib/features/`.
- **Strict tabular typography:** All live counters, distances, paces, elevations, and split values must use `KadenTypography.tabular(...)` (`FontFeature.tabularFigures()`).
- **Flat surfaces:** Prefer `1px` hairline borders (`KadenPalette.border`) over heavy elevation shadows.

## Pull Requests

- Keep changes focused and small.
- Add or update unit tests in `test/unit/` for analytics, GPS math, GPX, or database changes.
- Verify compact mobile layouts (`360×780`) in both Dark and Light modes via `test/widget/kaden_qa_test.dart`.
