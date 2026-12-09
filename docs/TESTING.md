# TESTING - Testing Strategy and Guide

> Status: documentation of the current implementation. The test suite today
> is a small set of pure-Dart unit tests. Widget, golden, and integration
> tests do not exist yet and are marked **planned**.

## 1. Testing strategy (Flutter test pyramid)

| Level | What it covers here | Status |
| --- | --- | --- |
| Unit tests | `LabelParser.parse` and the `CourierLabel` model logic (pure Dart, no widgets) | **Implemented** - 7 tests in `test/widget_test.dart` |
| Widget tests | `ScanPage` states, `SourceButtons` event dispatch, tab rendering | Not implemented (planned) |
| Golden (screenshot) tests | Theme/design-token rendering | Not implemented (planned) |
| Integration / E2E tests | Camera/gallery picking, ML Kit on device | Not implemented (no `integration_test/` directory, no Patrol/Maestro) |
| API/repository tests | n/a - there is no remote API or repository layer | Not applicable |
| State-management (bloc) tests | `ScanBloc` transitions with a fake picker/OCR service | Not implemented (planned; bloc constructor already accepts injected `OcrService`/`ImagePicker`) |

## 2. Existing tests

File: `test/widget_test.dart` (note: despite the name, it contains **unit**
tests, not widget tests - the original `MyApp` counter template test was
replaced because the app has no counter widget).

The 7 tests, grouped by `LabelParser.parse` behavior:

| Group | Test | Asserts |
| --- | --- | --- |
| sample text | parses sender and receiver | `sender.name == 'Ramesh Kumar'`, sender phone `9876543210`, `receiver.name == 'Sita Devi'`, receiver address `Kathmandu, Nepal` |
| sample text | extracts tracking numbers | `Tracking` group contains `1234567890123` under `Tracking Number (AWB)` |
| sample text | extracts COD amount and payment mode | `COD Amount == ['500']`, `Payment Mode == ['COD']` |
| sample text | extracts fragile handling instructions | `Handling` contains `Handle with care` |
| sample text | coverage reports detected tags | `coverage` is true for Sender/Receiver/Tracking/COD/Fragile, false for Parcel |
| QR codes | decodes QR payload into a tracking number | A `qrCode` payload `AWB: 123456` surfaces `123456` in the Tracking group |
| empty input | returns an empty label | Empty sender/receiver, no group `found`, no `coverage` value true |

Sample label text used by the tests (in `test/widget_test.dart`):

```
Sender: Ramesh Kumar
Sender Phone: 9876543210
Receiver: Sita Devi
Receiver Address: Kathmandu, Nepal
AWB: 1234567890123
Tracking Number (AWB): 1234567890123
Parcel: Pkg 1
COD: Rs 500
Fragile: handle with care
```

Verified result (2026-12-08, Flutter 3.44.0 / Dart 3.12.0):

```
00:00 +0: LabelParser.parse with sample text parses sender and receiver
00:00 +1: LabelParser.parse with sample text extracts tracking numbers
00:00 +2: LabelParser.parse with sample text extracts COD amount and payment mode
00:00 +3: LabelParser.parse with sample text extracts fragile handling instructions
00:00 +4: LabelParser.parse with sample text coverage reports detected tags
00:00 +5: LabelParser.parse with QR codes decodes QR payload into a tracking number
00:00 +6: LabelParser.parse with empty input returns an empty label
00:00 +7: All tests passed!
```

## 3. Running tests and coverage

```bash
flutter pub get
flutter analyze            # verified: "No issues found!"
flutter test               # verified: 7 tests pass

# Coverage (generated under coverage/lcov.info; /coverage/ is gitignored)
flutter test --coverage

# Single file / single test
flutter test test/widget_test.dart
flutter test --plain-name "coverage reports detected tags"
```

Coverage tooling note: there is no coverage upload, threshold gate, or CI
job in this repo. `/coverage/` is listed in `.gitignore`. Any coverage
percentage target is **planned**, not enforced.

## 4. Mocking approach

- No mocking package is used (`mocktail`/`mockito`/`bloc_test` are absent
  from `pubspec.yaml` and `pubspec.lock`).
- The intended seam already exists: `ScanBloc({OcrService? ocr, ImagePicker? picker})`
  accepts injected instances with production defaults. Bloc tests (planned)
  should pass hand-written fakes through this constructor rather than adding
  a framework immediately.
- `OcrService` and `ImagePicker` are concrete classes (not interfaces), so
  faking a bloc test may require subclassing or a small refactor to
  interfaces - decide deliberately and record it in `docs/ARCHITECTURE.md`.

## 5. Test data and fixtures

- Fixtures are inline constants in `test/widget_test.dart`
  (`kSampleLabelText`); there is no `test/fixtures/` directory and no
  golden-image assets.
- Sample texts, QR payloads, and expected `CourierLabel` values should stay
  synthetic - never commit real label photos or real personal data as test
  fixtures.

## 6. Device / OS test matrix (current knowledge)

| Platform | Unit tests | OCR/barcode on device | Notes |
| --- | --- | --- | --- |
| Android | runs via `flutter test` (host) | ML Kit plugins registered | Primary target; verify camera permission flow on a real device/emulator with a camera |
| iOS | runs via `flutter test` (host) | ML Kit plugins registered | **Blocked gap**: `Info.plist` lacks camera/photo-library usage descriptions - must fix before device testing |
| Web | runs via `flutter test` (host) | ML Kit not registered | `flutter build web` compiles (verified, incl. Wasm dry run), but scanning and the `dart:io` image preview are runtime-unsupported (see [FEATURES.md](FEATURES.md) §5) |
| Linux/macOS/Windows | runs via `flutter test` (host) | ML Kit not registered | Gallery picking via `file_selector_*`; scanning expected to fail |

No automated device matrix exists. Manual QA should cover at minimum:
Android camera capture, Android gallery pick, cancelled pick (no state
change), low-light/angled label photo (expect the "No text found" Snackbar),
dark mode, and copy-to-clipboard for a value chip and for JSON.

## 7. Coverage requirements

- Current: none enforced.
- Recommended (planned): parser unit tests are the priority because
  `lib/services/label_parser.dart` is the largest and riskiest file;
  add bloc tests for the four `ScanState` transitions; add at least one
  widget test that pumps `ScanPage` in `ScanInitial` and verifies the
  Camera/Gallery buttons exist.

## 8. Bug reporting process

No issue tracker is initialized in this directory (it is not currently a Git
repository). When reporting a parsing bug, attach:

1. The raw OCR text (from the "Raw text" tab) - synthetic/redacted if real.
2. The expected tags/fields vs. what the Summary shows.
3. Device, OS version, and whether the source was camera or gallery.
4. `flutter analyze` / `flutter test` output if the failure is build-related.

Do not attach real label photos containing personal data to public issues.

## 9. Related documents

- [DEBUGGING.md](DEBUGGING.md) - reproducing parser and ML Kit problems
- [ARCHITECTURE.md](ARCHITECTURE.md) - bloc/service seams used for testing
- [../AGENTS.md](../AGENTS.md) - pre-finish commands that must stay green
