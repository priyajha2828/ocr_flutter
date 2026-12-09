# ARCHITECTURE — Architecture and Data Flow Documentation

> Status: documentation of the current implementation. Assumptions and unknowns
> are marked.

## 1. Architectural patterns

The project does **not** use Clean Architecture, MVVM or MVC in the strict
sense. It uses a pragmatic, feature-oriented structure with the following
properties:

- **Feature-first layout**: code is organized by feature area
  (`bloc/`, `models/`, `services/`, `ui/`, `widgets/`, `theme/`).
- **Bloc pattern** for state management (see §4).
- **Manual dependency injection** via constructor parameters (see §3).
- **Layered presentation**: screens (`lib/ui/`) and shared widgets
  (`lib/widgets/`) consume bloc states; business logic lives in services and
  blocs.
- **No separate domain or data layer** exists yet (no `lib/domain/`,
  `lib/data/` or repository classes). Models are plain Dart classes in
  `lib/models/`.

Informal layers as they exist today (dependencies point downward only):

```mermaid
flowchart TD
    UI["Presentation: lib/ui + lib/widgets + lib/theme"] --> BLOC["State: lib/bloc - ScanBloc"]
    BLOC --> SVC["Services: lib/services - OcrService, LabelParser"]
    SVC --> PLAT["Platform: ML Kit plugins + image_picker"]
    SVC --> MODEL["Models: lib/models - CourierLabel"]
    BLOC --> MODEL
```

## 2. `lib/` folder structure

```
lib/
├── main.dart            # entry point: runApp(CourierOcrApp)
├── bloc/                # ScanBloc, scan_event.dart, scan_state.dart (part files)
├── models/              # courier_label.dart: ScannedCode, Party, TagGroup, CourierLabel, kTagOrder
├── services/            # ocr_service.dart (OcrService), label_parser.dart (LabelParser)
├── theme/               # app_theme.dart: AppTheme, AppSpacing, AppRadius, SuccessColors
├── ui/                  # scan_page.dart: ScanPage, _ResultView
└── widgets/             # scan_widgets.dart: SourceButtons, ScanHint, LabelPreview, SummaryTab, PartyTab, GroupTab, RawTextTab, SectionCard, EmptyTag, FieldsView, KeyValueRow, copyToClipboard
```

Responsibility of each:

| Folder | Responsibility |
| --- | --- |
| `lib/main.dart` | Creates the root `BlocProvider<ScanBloc>` and the `MaterialApp` with theme and `home: const ScanPage()`. |
| `lib/bloc/` | `ScanBloc` (extends `Bloc<ScanEvent, ScanState>`), events (`ScanRequested`, `ScanReset`), states (`ScanInitial`, `ScanLoading`, `ScanSuccess`, `ScanFailure`). |
| `lib/models/` | Immutable data models with `Equatable` and a `toJson()` on `CourierLabel` / `Party`. |
| `lib/services/` | `OcrService` (wraps ML Kit `TextRecognizer` + `BarcodeScanner`), `LabelParser` (pure Dart, regex-based parsing of OCR text + codes). |
| `lib/theme/` | Design tokens and theme definitions; no screens. |
| `lib/ui/` | Screen-level widgets (`ScanPage`, `_ResultView`). |
| `lib/widgets/` | Reusable building blocks shared by UI. |

## 3. Dependency injection

There is **no** service locator (no `get_it`, no `Provider` DI, no
`injectable`). Dependency injection is done by constructor parameters with
defaults:

```dart
class ScanBloc extends Bloc<ScanEvent, ScanState> {
  final OcrService _ocr;
  final ImagePicker _picker;

  ScanBloc({OcrService? ocr, ImagePicker? picker})
      : _ocr = ocr ?? OcrService(),
        _picker = picker ?? ImagePicker(),
        super(const ScanInitial()) { ... }
}
```

The bloc is created in `main.dart` and provided with `BlocProvider`:

```dart
return BlocProvider(
  create: (_) => ScanBloc(),
  child: MaterialApp(...),
);
```

This pattern allows tests to inject fakes (for example a fake `OcrService`
and a fake `ImagePicker`).

## 4. State management (flutter_bloc)

- Events: `ScanRequested` (with `ImageSource`), `ScanReset`.
- States: `ScanInitial`, `ScanLoading` (with `imagePath`), `ScanSuccess` (with
  `imagePath` and `label: CourierLabel`), `ScanFailure` (with `message`).
- Events and states extend `Equatable` and implement `props`.
- `ScanEvent`/`ScanState` are declared in `scan_event.dart` / `scan_state.dart`
  via `part of 'scan_bloc.dart';`.

State flow for a scan:

```mermaid
flowchart TD
    A[SourceButtons tap] --> B[ScanRequested event]
    B --> C{Image picked?}
    C -- no --> D[no state change]
    C -- yes --> E[ScanLoading]
    E --> F[OcrService.scan]
    F --> G{empty text and no codes?}
    G -- yes --> H[ScanFailure SnackBar]
    G -- no --> I[LabelParser.parse]
    I --> J[ScanSuccess with CourierLabel]
```

Data flow diagram (bloc → UI):

```mermaid
flowchart LR
    Event[ScanRequested] --> Bloc[ScanBloc]
    Bloc --> State[ScanState stream]
    State --> UI[BlocBuilder / BlocConsumer in ScanPage]
    UI --> V[Widgets: SourceButtons, _body, _ResultView, tab contents]
```

Scan sequence (single successful/failed pass through the layers):

```mermaid
sequenceDiagram
    participant U as User
    participant W as SourceButtons
    participant B as ScanBloc
    participant P as ImagePicker
    participant O as OcrService
    participant L as LabelParser
    U->>W: Tap Camera or Gallery
    W->>B: ScanRequested ImageSource
    B->>P: pickImage source
    P-->>B: XFile or null
    alt cancelled
        B-->>W: no state emitted
    else image chosen
        B-->>W: ScanLoading imagePath
        B->>O: scan imagePath
        O-->>B: OcrResult text blocks codes
        B->>L: parse text blocks codes
        L-->>B: CourierLabel
        B-->>W: ScanSuccess or ScanFailure
    end
```

## 5. Navigation / routing

- `MaterialApp` with `home: const ScanPage()`.
- Default `Navigator` (no Navigator 2.0, no go_router, no auto_route).
- There is exactly one route. No navigation between screens, no route guards.

## 6. Widget tree and component relationships

```mermaid
flowchart TD
    M[main.dart: CourierOcrApp] --> BP[BlocProvider ScanBloc]
    BP --> MA[MaterialApp theme AppTheme.light/dark themeMode system]
    MA --> SP[ScanPage Scaffold]
    SP --> AP[AppBar + copy JSON action when ScanSuccess]
    SP --> BC[BlocConsumer ScanBloc ScanState]
    BC --> P[Padding 16/16/16/0]
    P --> SB[SourceButtons]
    P --> E[_body(state)]
    E --> HI[ScanHint when ScanInitial]
    E --> LD[ListView: LabelPreview + progress when ScanLoading]
    E --> RV[_ResultView when ScanSuccess]
    RV --> P1[LabelPreview height 160]
    RV --> TB[TabBar kResultTabs]
    RV --> TV[TabBarView tab contents]
    TV --> T1[SummaryTab]
    TV --> T2[PartyTab Sender/Receiver]
    TV --> T3[GroupTab Tracking/Parcel/.../QR/Barcode]
    TV --> T4[RawTextTab]
    T3 --> SC[SectionCard]
    SC --> FV[FieldsView]
    FV --> KC[ActionChip copy]
    T2 --> KV[KeyValueRow]
    RV --> COPY[copyToClipboard]
```

Key relationships:

- `ScanPage` builds `SourceButtons` and dispatches `ScanRequested` events
  through `context.read<ScanBloc>()`.
- `ScanPage`'s `BlocConsumer` builder switches on the state to show the hint,
  the loading view, or the result view.
- `_ResultView` uses `DefaultTabController` with `kResultTabs` length and
  `TabBarView`; each tab's content is chosen by `_tabContent(tab)`.
- `SummaryTab` uses `DefaultTabController.of(context).animateTo(i)` when a
  tag chip is tapped.
- Tab dot logic: `_detected(tab)` in `lib/ui/scan_page.dart`; detected tabs
  show an 8x8 dot colored via the `SuccessColors` extension
  (`context.success.success`).

## 7. Error handling and logging

- No logging framework is used (no `logger`, no `debugPrint`, no Crashlytics
  or Sentry).
- Error handling is local to the scan flow:
  - `ScanBloc._onRequested` wraps the flow in `try/catch` and emits
    `ScanFailure('Scan failed: $e')` on exceptions.
  - Empty OCR text + no codes →
    `ScanFailure('No text found. Try a sharper, well-lit, flat photo of the
    label.')`.
  - `ScanPage`'s `BlocConsumer` listener shows a SnackBar for
    `ScanFailure` messages.
- User-initiated copy actions show a SnackBar ("Copied $text").

## 8. Platform channels and native integrations

Custom platform channels: none.

Native integrations via Flutter plugins (declared in `pubspec.lock` and
`.flutter-plugins-dependencies`):

| Plugin | Platforms | Used for |
| --- | --- | --- |
| `image_picker` (+ platform impls) | Android, iOS, Linux, macOS, Windows, Web | Camera/gallery image picking (`ImagePicker.pickImage`). |
| `google_mlkit_text_recognition` | Android, iOS | On-device OCR (`TextRecognizer`). |
| `google_mlkit_barcode_scanning` | Android, iOS | Barcode/QR scanning (`BarcodeScanner`). |
| `path_provider` (+ platform impls) | Android, iOS, Linux, macOS, Windows | File path resolution for picked images (transitive plugin, not used directly in app code). |
| `jni`, `jni_flutter` | Android | JNI plumbing for plugins. |
| `file_selector_*` | Linux, macOS, Windows | File picking plumbing for image_picker. |
| `flutter_plugin_android_lifecycle` | Android | Lifecycle events for image_picker. |

Native code present:

- `android/app/src/main/kotlin/com/example/tag_reader/MainActivity.kt` —
  standard `FlutterActivity`.
- `ios/Runner/AppDelegate.swift`, `ios/Runner/SceneDelegate.swift` — standard
  Flutter template (implicit engine delegate).
- `macos/Runner/AppDelegate.swift` — standard FlutterMacOS template.
- No custom Kotlin/Swift/Obj-C logic.

## 9. Build flavors / environments

- No flavors are configured (no `--flavor`, no `productFlavors`, no
  `dart-define` usage).
- Environment-specific configuration: none. `android/local.properties`
  contains machine-specific SDK paths (see docs/SETUP.md).
- Android release signing currently falls back to the debug signing config
  (template TODO in `android/app/build.gradle.kts`).

## 10. Third-party services

Direct dependencies:

- `flutter_bloc` + `equatable` (state and value equality).
- `image_picker`.
- `google_mlkit_text_recognition`, `google_mlkit_barcode_scanning`.
- `google_fonts` (font loading).
- `cupertino_icons`.

Transitive-only (do not import from app code unless promoted to direct):
`http`, `provider`, `logging`, `collection`, `meta`, etc.

No Firebase, no Supabase, no REST/GraphQL/gRPC/WebSocket client, no remote
config.

## 11. Authentication flow

Not implemented. There is no auth code, no login screen, no token storage,
no route guards. See docs/AUTH.md (which states "not implemented").

## 12. Deployment architecture

| Concern | Current state |
| --- | --- |
| Runtime | On-device only; ML Kit inference runs on the phone, there is no server |
| Backend | None (no API, database, storage, or remote config) |
| Stores | No store configuration exists (no Play/App Store metadata beyond template files); listing assets are placeholders (see docs/RELEASE.md) |
| CI/CD | None found (no GitHub Actions, Fastlane, Codemagic files) |
| Updates | Store rebuilds only — no OTA/remote-config mechanism exists

## 13. Architectural decisions and open questions

1. The project is not Clean Architecture; if it grows, consider introducing
   `lib/domain/` and `lib/data/` layers with repository interfaces
   (see docs/PLAN.md).
2. No dependency injection framework; constructor injection is used.
3. The label parser is a set of static regexes in a single file, covered only
   by the 7 sample unit tests in `test/widget_test.dart`; there are no bloc,
   widget, golden, or integration tests yet (see docs/TESTING.md).
4. The OCR recognizer uses the Latin script only.
