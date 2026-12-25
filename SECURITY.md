# Security & Privacy

## Offline-First Guarantee

**Kaden** is engineered so your location history never leaves your device unless you explicitly export or share it:

- **Zero accounts, zero cloud sync, zero analytics SDKs.** All runs, GPS trackpoints, splits, routes, and shoe mileage live exclusively inside the local SQLite database (`kaden.db`).
- **Map tiles:** Standard and topographic map layers are fetched directly from free public OpenStreetMap / OpenTopoMap tile servers using the `com.kaden.app` user agent. No personal metadata, routes, or athlete identifiers are transmitted to tile servers.
- **User-controlled exports:** `.gpx` activity/route exports, JSON backups, and PNG Share Cards are generated locally on-device and handed off only through the OS share sheet when you tap Share/Export.

## Reporting a Vulnerability

If you discover a security or privacy issue in Kaden, please open a private security advisory via GitHub's **Security → Advisories → Report a vulnerability** page rather than posting sensitive exploit details in a public issue.
