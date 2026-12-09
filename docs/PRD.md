# PRD — Product Requirements Document

> Status: **draft for the current prototype**
> This document describes the existing Flutter app only. Features that are not
> implemented are listed under "Out of scope / planned".

## 1. App overview and problem statement

**Product name:** tag_reader (display name "Tag Reader" on iOS, "tag_reader" on
Android, MaterialApp title `Courier Label Scanner`).

**Overview:** The app scans physical courier / delivery labels. The user picks
a photo (camera or gallery). The app runs Google ML Kit text recognition
(OCR) and barcode/QR scanning on the image, parses the raw OCR text into
structured tag data, and shows the result in a tabbed UI.

**Problem statement:** Courier labels (receipts, waybills, consignment notes)
contain a lot of semi-structured text (sender, receiver, tracking number,
parcel details, COD, fragile handling, QR payloads, …). Currently a human has
to read the photo and manually re-type the information. The app removes that
manual transcription step by extracting and structuring the data on device.

## 2. Objectives and success metrics

Objectives:

1. Let the user capture a label photo from the camera or the gallery.
2. Extract text and barcodes/QR codes from the image using on-device ML Kit.
3. Parse the extracted text into a typed model (`CourierLabel`) with sender,
   receiver, and tag groups (Tracking, Parcel, Delivery, Pickup, COD, Return,
   Express, Fragile, QR, Barcode, Other).
4. Present the parsed data in a readable, scrollable, tabbed result view with
   copy-to-clipboard actions.

Success metrics (to be defined; none are currently measured):

- The parse produces expected sender/receiver and tag values for a set of
  sample label texts (see `test/widget_test.dart`).
- The app starts and renders the scan screen without errors.
- No crash for cancelled image picking.

## 3. Target users and personas

- **Courier / logistics worker** — needs to quickly capture a label and see the
  extracted information (names, addresses, tracking number, COD, fragile
  handling).
- **Warehouse / customer support agent** — may re-check a label photo and copy
  values without retyping.
- Personas are assumptions: no user research has been performed.

## 4. Supported platforms and minimum OS versions

Platform support is currently provided by the Flutter multi-platform template
(Android, iOS, web, Linux, macOS, Windows folders all exist).

| Platform | Notes | Minimum version (verified in config) |
| --- | --- | --- |
| Android | `android/` present. Application ID `com.example.tag_reader`. Uses Kotlin (`MainActivity.kt`). | Flutter defaults via `flutter.minSdkVersion` / `flutter.targetSdkVersion` in `android/app/build.gradle.kts` (resolved by the Flutter Gradle plugin at build time) |
| iOS | `ios/` present. Bundle ID `com.example.tagReader`. Uses Swift (`AppDelegate.swift`, `SceneDelegate.swift`). | iOS 13.0 (`IPHONEOS_DEPLOYMENT_TARGET` in `ios/Runner.xcodeproj/project.pbxproj`) |
| Web | `web/` present (`index.html`, `manifest.json`). `flutter build web --debug` compiles (incl. Wasm dry run), but scanning/preview are runtime-unsupported — see docs/FEATURES.md §5 | n/a (browser-dependent) |
| Linux | `linux/` present (CMake, GTK). | No explicit minimum in `linux/CMakeLists.txt` |
| macOS | `macos/` present (Xcode project, AppKit). Bundle ID `com.example.tagReader`. | macOS 10.15 (`MACOSX_DEPLOYMENT_TARGET` in `macos/Runner.xcodeproj/project.pbxproj`) |
| Windows | `windows/` present (CMake, Win32). | No explicit minimum in the runner CMake files |

## 5. Functional requirements

FR-1: The user can start the app and see the scan screen (hint text, camera and
gallery buttons).
FR-2: The user can pick the camera as the image source (`ImageSource.camera`).
FR-3: The user can pick the gallery as the image source (`ImageSource.gallery`).
FR-4: Cancelling the image picker must not change the current state.
FR-5: After an image is chosen, a loading state is shown with a preview of the
chosen image.
FR-6: OCR + barcode scanning runs on the chosen image (`OcrService.scan`).
FR-7: If the OCR text is empty and no barcode/QR codes were found, a failure
message is shown ("No text found. Try a sharper, well-lit, flat photo of the
label.") via a SnackBar.
FR-8: If an exception occurs, a failure message ("Scan failed: …") is shown.
FR-9: A successful scan produces a `ScanSuccess` state with the parsed
`CourierLabel`.
FR-10: The result view shows: label preview, a tab bar with tabs
`Summary, Sender, Receiver, Tracking, Parcel, Delivery, Pickup, COD, Return,
Express, Fragile, QR, Barcode, Raw text`, tab content for each tab, a summary
("Tags detected: x / 12") with progress and per-tag chips that jump to the
matching tab, and a dot on tabs whose data was detected.
FR-11: Sender/Receiver tabs show name, phones, email, address, postal code and
GSTIN when present.
FR-12: Tag tabs (Tracking, Parcel, Delivery, Pickup, COD, Return, Express,
Fragile) show each extracted field as a label with tappable value chips
(`FieldsView`); Sender/Receiver tabs use label/value rows (`KeyValueRow`).
FR-13: QR and Barcode tabs show the scanned codes.
FR-14: "Raw text" tab shows the complete OCR text (selectable).
FR-15: Values can be copied to the clipboard (copy icon on rows, copy chips on
field values, and a "Copy as JSON" action in the AppBar when a result is
present). Copying serializes the label via `CourierLabel.toJson()`.
FR-16: Light and dark themes are supported (`themeMode: ThemeMode.system`).

## 6. Non-functional requirements

- **Performance:** ML Kit processing is asynchronous (the bloc `await`s its
  result); the UI must not block while scanning (loading state with progress
  indicator; `ScanLoading`).
- **Offline support:** the current implementation makes no app/backend network
  calls; ML Kit and the picker work without network. The one exception is
  font loading via `google_fonts`, which may require network on first run
  (known limitation, see docs/DESIGN.md / docs/INTEGRATIONS.md §6).
- **Battery:** single image processing pass; no continuous scanning.
- **App size:** ML Kit text recognition + barcode scanning AARs are bundled
  (they are dependencies in `pubspec.lock`).
- **Startup time:** no explicit requirements; startup involves loading ML Kit
  engines on first scan.
- **Threading:** ML Kit API is async; the bloc awaits results.

## 7. User stories

- US-1: As a user, I want to tap "Camera" so that I can take a photo of a
  courier label.
- US-2: As a user, I want to tap "Gallery" so that I can choose a label photo
  from my device.
- US-3: As a user, I want to see a preview of the chosen image while OCR runs.
- US-4: As a user, I want to see a structured result (sender, receiver,
  tracking, …) after a scan.
- US-5: As a user, I want to copy individual values or the whole result as
  JSON.

## 8. Use cases

UC-1: User takes a photo of a courier label → app extracts text and barcodes →
user views the parsed result.
UC-2: User picks a label image from the gallery → same as UC-1.
UC-3: User taps a value (or chip) → value is copied to clipboard and a SnackBar
confirms.

## 9. Business rules

- The parser recognizes the following tag names (order in `kTagOrder`):
  Sender, Receiver, Tracking, Parcel, Delivery, Pickup, COD, Return, Express,
  Fragile, QR, Barcode.
- Sender/Receiver are split by header keywords — sender side:
  sender/shipper/consignor/ship from/return address/return to/RTO/sold by/from;
  receiver side: receiver/recipient/consignee/ship
  to/deliver to/delivery address/customer/bill to/dispatch to/to (`_senderKw`
  / `_receiverKw` in `lib/services/label_parser.dart`) — or, as a fallback, by
  position of address blocks (see docs/API.md §5.1).
- Phone numbers are recognized by international regexes (including +977
  numbers); emails by a standard email regex; GSTIN/PAN by specific patterns;
  postal codes as 5-6 digit numbers.
- QR payloads are decoded as JSON, URL (+ query parameters), or
  `key:value|key=value` pairs.
- Barcode/QR values that look like tracking numbers are also surfaced under
  Tracking.

## 10. Scope and limitations

- Single screen; no navigation between screens (no routes beyond the initial
  `home: ScanPage`).
- No authentication, no user accounts, no cloud sync, no history stored on
  device (no SharedPreferences/Hive/Isar/Drift usage).
- Parsing is heuristic/regex-based; accuracy depends on image quality.
- The OCR recognizer is configured with the Latin script only (see
  `lib/services/ocr_service.dart`).
- No localization (no `intl`), no RTL support, no notifications, no deep
  links, no payments, no ads.

## 11. Future enhancements (planned)

- Navigation (go_router / named routes) for multiple screens.
- Local persistence (SQLite/Drift, Hive) for scan history.
- Remote API integration and authentication (see docs/API.md, docs/AUTH.md).
- Localization (intl / AppLocalizations) and RTL support.
- Devanagari script support for OCR (the code comment suggests it).
- Error reporting (Crashlytics/Sentry).
- Golden/widget tests for the result views.

## 12. Acceptance criteria

- `flutter analyze` reports no issues.
- `flutter test` passes (current unit tests in `test/widget_test.dart`).
- The scan screen renders the hint and the two source buttons.
- A sample label text parses into the expected sender, receiver, tracking,
  COD, fragile values (covered by the unit tests).
- Light/dark/system theme switching works.
