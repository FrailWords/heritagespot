# HeritageSpot

**A 100% offline guide to India's temples, mosques, churches, forts, and monuments.**

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

<p align="center">
  <img src="docs/screenshots/01_home.jpg" width="200" alt="Home screen">
  <img src="docs/screenshots/07_tajmahal.jpg" width="200" alt="Site detail — Taj Mahal">
  <img src="docs/screenshots/06_hindi_detail.jpg" width="200" alt="Site detail in Hindi">
  <img src="docs/screenshots/05_language.jpg" width="200" alt="Language settings">
</p>

- 📱 **[App Store](https://apps.apple.com/in/app/heritagespot/id6743646320)** · [Google Play](https://play.google.com/store/apps/details?id=com.heritage.spot)
- 🌐 **[Website](https://heritagespotapp.com/)**

## What it is

HeritageSpot is a Flutter app covering 300 heritage sites across every region of India — from world-famous landmarks to lesser-known cultural treasures. Everything is bundled into the app itself: no login, no network calls, no signal required, even at a remote hill temple.

- **Deep site profiles** — history, architecture, associated deities/saints/historical figures, visiting information, significance, and FAQs for every site, not just a photo and a blurb
- **10 languages** — English, Hindi, Tamil, Telugu, Kannada, Malayalam, Bengali, Gujarati, Odia, Marathi
- **Browse by region/state**, filter by site type, or search instantly
- **Near Me** — find sites close to your current location, entirely on-device
- **Share** any site or scan a QR code to send it to someone else
- **Zero data collection** — no accounts, no analytics, no ads, no network requests of any kind

## Tech stack

- **Flutter/Dart**, targeting Android and iOS
- **SQLite** (via `sqflite`) — the entire dataset ships as a gzip-compressed database bundled as an asset, decompressed on first launch
- **WebP images** — all site cover images pre-compressed and bundled locally
- **`geolocator`** for on-device-only location (Near Me, distance badges)
- **`google_fonts`** (Rubik for headings, Open Sans for body/labels)
- No backend, no API, no cloud dependency at runtime

## Getting started

```bash
git clone https://github.com/FrailWords/heritagespot.git
cd heritagespot/mobile
flutter pub get
flutter run
```

This repo ships with a **small sample dataset** (a handful of example sites) so the app builds and runs out of the box — see [Data & Privacy](#data--privacy) below for why the full dataset isn't here.

## Architecture

```
mobile/
├── lib/
│   ├── models/          # HeritageSite and nested data classes
│   ├── screens/          # Home, Regional Browse, Near Me, Site Detail, Language Settings
│   ├── services/          # DatabaseService (SQLite), HeritageSiteService, LocationService
│   ├── widgets/            # Shared UI components
│   └── theme/                # Brand colors, typography
├── assets/
│   ├── heritage_spot.db.gz   # Bundled SQLite database (sample data in this repo)
│   └── images/sites/          # Site cover images, WebP (sample data in this repo)
└── android/, ios/                # Platform projects
```

The database is built by a separate export pipeline (not included here — see [Data & Privacy](#data--privacy)) and dropped into `assets/heritage_spot.db.gz` as a single compressed file. `DatabaseService` decompresses it into the app's local storage on first launch and queries it read-only from then on — there's no runtime write path, no sync, no backend.

## Data & Privacy

The code here is fully open source. The **300-site, 10-language dataset** that ships in the actual published app is not — it represents a lot of curation, research, and translation work, and lives in a private pipeline outside this repo.

**We'd still love your help growing it.** If you want to contribute a new site, correct something on an existing one, or contribute an image, see **[CONTRIBUTING.md](CONTRIBUTING.md)** — that's the contribution we want most, more than code. Submissions are reviewed manually and, once accepted, translated and imported into the real dataset for a future app release.

## Contributing

- **Heritage site data or images** — see [CONTRIBUTING.md](CONTRIBUTING.md). This is the main way to contribute.
- **Code** (bug fixes, small features) — also covered in [CONTRIBUTING.md](CONTRIBUTING.md), standard fork/branch/PR flow.

## License

MIT — see [LICENSE](LICENSE). This covers the app's source code. It does not extend to the HeritageSpot name/branding or to the curated site content, which is not included in this repo.
