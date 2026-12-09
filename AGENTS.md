# AGENTS.md — Project Instructions for AI Coding Agents

This file gives AI coding agents (and human contributors) the rules to follow
when working in the `tag_reader` Flutter project. It is based on the actual
implementation; where something is not implemented, it is marked as
**unknown / planned**.

## Project overview

- Package name: `tag_reader` (see `pubspec.yaml`).
- App display name: "Tag Reader" (iOS `CFBundleDisplayName`), Android label is
  `tag_reader`, MaterialApp title is `Courier Label Scanner`.
- Version: `1.0.0+1` in `pubspec.yaml`.
- Dart SDK constraint: `^3.12.0`; installed toolchain: Flutter 3.44.0 / Dart 3.12.0.
- What the app does: pick a photo of a courier label (camera or gallery), run
  ML Kit OCR + barcode scanning, parse the raw text into structured tag data
  (Sender, Receiver, Tracking, Parcel, Delivery, Pickup, COD, Return, Express,
  Fragile, QR, Barcode, Other), and show the results in tabbed views.

## Source of truth

All decisions below are derived from the current code. If code and this file
disagree, fix one of them in the same change.

## 1. Commands to run before finishing any task

Run these in order; all must pass:

```bash
flutter pub get
flutter analyze
flutter test
```

Optional (not currently used by the project, but standard for Flutter):

```bash
dart format .
dart run build_runner build --delete-conflicting-outputs   # only if codegen is added
flutter build apk --debug
```

There is no CI configuration in this repository (no GitHub Actions, Fastlane,
Codemagic files were found).

## 2. Analysis options

`analysis_options.yaml` currently only includes:

```yaml
include: package:flutter_lints/flutter.yaml
```

with no additional rules enabled. Treat the `flutter_lints` defaults as the
baseline; do not add platform-specific lint overrides without a clear reason.

## 3. Naming conventions

Observed conventions in this codebase:

| Item | Convention | Examples |
| --- | --- | --- |
| Dart files | `snake_case.dart` | `scan_bloc.dart`, `courier_label.dart`, `app_theme.dart` |
| Directories | `snake_case` | `lib/bloc`, `lib/services`, `lib/ui`, `lib/widgets`, `lib/theme` |
| Classes | `PascalCase` | `ScanBloc`, `OcrService`, `CourierOcrApp`, `SectionCard` |
| Private classes / members | leading `_` | `_ResultView`, `_body`, `_onRequested` |
| Constants (public, top-level) | `k` prefix + camelCase | `kResultTabs`, `kTabIcons`, `kTagOrder` |
| Variables | `camelCase` | `rawText`, `imagePath` |
| Functions / methods | `camelCase` | `parse`, `scan`, `copyToClipboard` |
| Events (bloc) | descriptive, no `Event` suffix needed | `ScanRequested`, `ScanReset` |
| States (bloc) | descriptive, no `State` suffix needed | `ScanInitial`, `ScanLoading`, `ScanSuccess`, `ScanFailure` |
| Interfaces / abstracts | suffix `Interface` / `Abstract` | (none currently) |

## 4. Folder structure and feature-addition guidelines

Current structure:

```
lib/
├── main.dart            # entry point: runApp(CourierOcrApp)
├── bloc/                # one folder per feature: ScanBloc + scan_event.dart + scan_state.dart (part files)
├── models/              # data models (CourierLabel, Party, TagGroup, ScannedCode)
├── services/            # OcrService (ML Kit), LabelParser (pure Dart)
├── theme/               # AppTheme, design tokens (AppSpacing, AppRadius), SuccessColors extension
├── ui/                  # screens (ScanPage)
└── widgets/             # shared/reusable widgets (SourceButtons, LabelPreview, SectionCard, ...)
```

Rules for adding a feature:

1. Create a feature folder under `lib/` (for example `lib/feature_name/`) containing
   its bloc (with `part` files for events/states), models, services, UI and widgets.
2. Keep the existing top-level folders (`bloc/`, `models/`, `services/`, `ui/`,
   `widgets/`, `theme/`) for cross-cutting concerns; do not create a parallel
   `domain/` or `data/` layer unless the architecture is refactored (see
   docs/ARCHITECTURE.md).
3. Never move or rename existing files unless a documentation update is included.

## 5. Architecture and state management rules

- State management is **flutter_bloc** (Bloc pattern) with `Equatable`
  states and events. Do not introduce Provider, Riverpod, Bloc/Cubit
  alternatives, GetX or MobX for new features without an explicit decision
  recorded in docs.
- Bloc files use `part` files: `scan_bloc.dart` declares `part 'scan_event.dart';`
  and `part 'scan_state.dart';`, and the part files start with
  `part of 'scan_bloc.dart';`.
- Events and states must extend `Equatable` and implement `props`.
- Business logic belongs in services (`OcrService`, `LabelParser`) and blocs,
  **not** in widgets. Widgets only read state and dispatch events via
  `context.read<ScanBloc>()` / `context.watch<ScanBloc>()` / `BlocBuilder` /
  `BlocConsumer`.
- Constructor injection is used for testability: `ScanBloc({OcrService? ocr, ImagePicker? picker})`.
  New dependencies should follow the same pattern: constructor parameters with
  sensible defaults, so tests can inject fakes.
- A bloc disposes its native resources in `close()` (see `ScanBloc.close()`).

## 6. Widget guidelines

- Prefer `const` constructors for widgets and const collections
  (`const SourceButtons()`, `const SizedBox(height: 12)`).
- Keep widgets small and single-purpose; extract reusable widgets into
  `lib/widgets/` (existing: `SourceButtons`, `ScanHint`, `LabelPreview`,
  `SummaryTab`, `PartyTab`, `GroupTab`, `RawTextTab`, `SectionCard`, `EmptyTag`,
  `FieldsView`, `KeyValueRow`).
- Avoid rebuilding the whole screen on every state change: use
  `BlocBuilder`/`BlocConsumer` (as `ScanPage` does) and let each widget rebuild
  only for the data it needs.
- No business logic in widgets: parsing, OCR and formatting decisions live in
  `lib/services/label_parser.dart`, `lib/services/ocr_service.dart` and the
  bloc.
- Use the design tokens from `lib/theme/app_theme.dart`
  (`AppSpacing`, `AppRadius`) instead of hard-coded values.
- Use theme extension accessors such as `context.success.success` (defined by
  the `SuccessColors` extension in `lib/theme/app_theme.dart`) instead of raw
  success colors.

## 7. Async code, null safety and error handling

- The project is null-safe (Dart SDK `^3.12.0`); all new code must be null-safe.
- Async code: always handle `await`ed results; do not block the UI thread.
  OCR/ML Kit calls are platform channel / method channel based and may throw
  synchronously or asynchronously; `ScanBloc._onRequested` wraps the flow in
  `try/catch` and emits `ScanFailure` on error.
- UI error feedback for scan failures is done through a SnackBar in the
  `BlocConsumer` listener (see `lib/ui/scan_page.dart`).
- Never leave `BuildContext` usage across `await` gaps (use `mounted` checks
  before calling `setState`/navigation after an await).

## 8. Code generation

No code generation is currently configured (no `build_runner`,
`json_serializable`, `freezed`, or `injectable`). If/when codegen is added,
run:

```bash
dart run build_runner build --delete-conflicting-outputs
```

## 9. Dependency rules

Direct dependencies are declared in `pubspec.yaml`. Rules:

- Only add packages that are actually used by the app (direct dependencies,
  not transitive).
- Prefer packages already in `pubspec.lock` (flutter_bloc, equatable,
  image_picker, google_mlkit_*, google_fonts, cupertino_icons, flutter_lints).
- Run `flutter pub get` after changing `pubspec.yaml`.
- Do not commit secrets; use `--dart-define` or environment-specific config
  files that are gitignored (none are currently configured).
- `provider`, `http` and others currently in the lock file are transitive
  dependencies; do not import them from app code unless they become direct
  dependencies.

## 10. Testing requirements

- `flutter test` must pass. Currently `test/widget_test.dart` contains unit
  tests for `LabelParser` (sender/receiver parsing, tracking/COD/fragile
  extraction, QR payload decoding, empty input).
- New pure logic (parser, model mapping) should get unit tests; widget tests
  should use `flutter_test` and pump widgets with the needed `BlocProvider`
  and theme.
- Do not add tests that require network access or a device.
- See docs/TESTING.md for the full testing strategy.

## 11. Security requirements

- Never hard-code API keys, tokens, keystore passwords, or `google-services.json`
  contents in Dart code or documentation.
- The project currently has no authentication, networking or storage code.
  If such code is added, follow docs/AUTH.md, docs/API.md and docs/DEBUGGING.md.
- Keep `android/local.properties` machine-specific; do not commit it.

## 12. Git conventions

The directory is not currently a Git repository. When it is initialized:

- Branch per feature: `feature/<short-name>`, `fix/<short-name>`, `docs/<short-name>`.
- Commit messages: Conventional Commits, e.g.
  `feat(scan): add parcel dimension parsing`, `fix(ui): correct import path`,
  `docs: add architecture overview`.
- PR checklist: `flutter pub get`, `flutter analyze`, `flutter test` all pass;
  no secrets committed; documentation updated for behavior changes.

## 13. Rules for modifying existing code

- Do not rewrite existing Dart code unnecessarily; make targeted changes.
- Fix broken import paths when you touch a file (this was required once:
  `lib/ui/scan_page.dart` imported `widgets/scan_widgets.dart` instead of
  `../widgets/scan_widgets.dart`, and `lib/widgets/scan_widgets.dart` used
  `../../` for imports that resolve to `../`). After import fixes,
  `flutter analyze` must pass.
- Preserve public API names (class names, widget names, constants) unless a
  documented breaking change is intended.
- Update the relevant docs/ files in the same change when behavior changes.

## 14. Known issues (as of this writing)

- `android/app/build.gradle.kts`: release build type signs with the debug
  signing config (template TODO).
- No build flavors, no signing config files, no CI, no FVM config.
- No local database, no remote API, no authentication, no push notifications,
  no localization (`intl`/`AppLocalizations` absent).
- `lib/services/ocr_service.dart` creates the `TextRecognizer` with
  `TextRecognitionScript.latin` even though a comment mentions Devanagari;
  Nepali/Hindi support is not configured.
