# tag_reader

A Flutter application for scanning courier / delivery labels.

The app lets the user take or pick a photo of a courier label (via the camera or
the device gallery), runs Google ML Kit text recognition (OCR) and barcode
scanning on it, parses the raw text, and presents the extracted information
as structured, tabbed results:

- **Sender** / **Receiver** parties (name, phones, email, address, postal code, GSTIN)
- **Tracking** (AWB / waybill / order / invoice / reference / carrier)
- **Parcel** (parcel ID, weight, dimensions, size, pieces, declared value, contents)
- **Delivery** (address, postal code, instructions, landmark, expected delivery)
- **Pickup** (location, contact, time)
- **COD** (amount, payment mode)
- **Return** (return shipment ID, return type)
- **Express** (service level / type, priority delivery)
- **Fragile** (handling instructions)
- **QR** codes (decoded payloads)
- **Barcode** codes (shipment identifiers)
- **Other** (dates, GSTIN, PAN, emails, phones, routing / sort code)
- **Raw text** (the complete OCR output)

## Features

- Camera or gallery image source selection (`image_picker`).
- On-device OCR via `google_mlkit_text_recognition` and barcode/QR detection via
  `google_mlkit_barcode_scanning`.
- Heuristic parsing of the OCR text into the structured tag model in
  `lib/models/courier_label.dart` (regex-based, no training data required).
- Result screen with a scrollable tab bar, per-tab detection dots, summary
  progress, tap-to-copy values, and a "Copy as JSON" action.
- Light/dark theme support (`ThemeMode.system`) with a custom Material 3 design
  system defined in `lib/theme/app_theme.dart`.

## Screenshots

_No screenshots are captured yet (placeholder section)._ When UI screenshots
are added (e.g. under `docs/screenshots/`), embed them here — the initial
state, loading state, and a result with tabs detected. There is currently no
golden/screenshot-test infrastructure (see [docs/TESTING.md](docs/TESTING.md)).

## Technology stack

| Area | Technology | Version (from `pubspec.yaml` / `pubspec.lock`) |
| --- | --- | --- |
| Framework | Flutter | 3.44.0 (installed; lock requires `>=3.44.0`) |
| Dart | Dart | 3.12.0 (`^3.12.0` in `pubspec.yaml`) |
| State management | flutter_bloc (Bloc pattern) | ^8.1.5 (locked 8.1.6) |
| Models | equatable | ^2.0.5 (locked 2.1.0) |
| Image picking | image_picker | ^1.0.7 (locked 1.2.4) |
| OCR | google_mlkit_text_recognition | ^0.13.0 (locked 0.13.1) |
| Barcodes / QR | google_mlkit_barcode_scanning | ^0.12.0 (locked 0.12.1) |
| Fonts | google_fonts | ^6.2.1 (locked 6.3.3) |
| Icons | cupertino_icons | ^1.0.8 (locked 1.0.9) |
| Lints | flutter_lints | ^6.0.0 (locked 6.0.0) |

The `http` package and `provider` are present in `pubspec.lock`, but only as
transitive dependencies; the app code does not use them directly.

## Documentation

Full documentation is in the [`docs/`](docs/) directory:

| Document | Contents |
| --- | --- |
| [docs/PRD.md](docs/PRD.md) | Product requirements |
| [docs/DESIGN.md](docs/DESIGN.md) | UI/UX design |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | Architecture and data flow |
| [docs/DATABASE.md](docs/DATABASE.md) | Local & remote data storage |
| [docs/API.md](docs/API.md) | API consumption |
| [docs/PLAN.md](docs/PLAN.md) | Roadmap and phases |
| [docs/FEATURES.md](docs/FEATURES.md) | Feature inventory |
| [docs/SETUP.md](docs/SETUP.md) | Local setup |
| [docs/AUTH.md](docs/AUTH.md) | Authentication |
| [docs/MCP.md](docs/MCP.md) | MCP tooling |
| [docs/INTEGRATIONS.md](docs/INTEGRATIONS.md) | Third-party integrations |
| [docs/TESTING.md](docs/TESTING.md) | Testing strategy |
| [docs/DEBUGGING.md](docs/DEBUGGING.md) | Debugging guide |
| [docs/RELEASE.md](docs/RELEASE.md) | Release & deployment |

Additional root-level documents: [AGENTS.md](AGENTS.md).

## Prerequisites

- Flutter SDK 3.44.0 or newer (Dart SDK 3.12.0 or newer) — see [docs/SETUP.md](docs/SETUP.md).
- For Android builds: Android Studio / Android SDK (see `android/local.properties`).
- For iOS builds: macOS with Xcode (see [docs/SETUP.md](docs/SETUP.md)).

## Installation

```bash
flutter pub get
```

## Environment configuration

None required today: there are no `.env` files, no `--dart-define` values, no
build flavors, and no backend/Firebase configuration (see
[docs/SETUP.md](docs/SETUP.md) §8). `android/local.properties` only holds
machine-local SDK paths.

## Running

```bash
flutter run                 # debug on connected device / emulator
flutter run --release      # release
```

There are currently **no build flavors** configured (no `--flavor` flags,
no `productFlavors` in `android/app/build.gradle.kts`).

## Building

```bash
# Android (APK)
flutter build apk

# Android (AAB)
flutter build appbundle

# iOS
flutter build ios --release

# Web
flutter build web
```

Signing note: the Android release build type currently uses the debug signing
config (template TODO). Real signing configuration (keystore) is not yet set up.

## Testing

```bash
flutter test
flutter analyze
```

## Project structure

```
project-root/
├── docs/            # project documentation
├── lib/
│   ├── main.dart
│   ├── bloc/        # ScanBloc + events/states
│   ├── models/      # CourierLabel, Party, TagGroup, ScannedCode
│   ├── services/    # OcrService (ML Kit), LabelParser
│   ├── theme/       # AppTheme, design tokens, SuccessColors extension
│   ├── ui/          # ScanPage
│   └── widgets/     # reusable scan widgets
├── test/
├── android/
├── ios/
├── web/
├── linux/
├── macos/
├── windows/
├── pubspec.yaml
└── AGENTS.md
```

## Contributing

See [AGENTS.md](AGENTS.md) for coding standards, architecture rules and the
pre-task command list. Summary of required checks before finishing a task:

```bash
flutter pub get
flutter analyze
flutter test
```

## License

No license has been declared for this project.
