# INTEGRATIONS - Third-Party Packages and Services

> Status: documentation of the actual implementation. Packages that appear in
> `pubspec.lock` only as transitive dependencies are labelled as such and are
> not imported by app code.

## 1. Direct third-party packages

(All rows are direct dependencies except `bloc`, which is the transitive core
of `flutter_bloc` and is listed for completeness.)

Versions below are from `pubspec.yaml` (declared constraint) and
`pubspec.lock` (resolved version, verified 2026-12-10).

| Package | Constraint (`pubspec.yaml`) | Resolved (`pubspec.lock`) | Used in | Purpose |
| --- | --- | --- | --- | --- |
| `flutter_bloc` | `^8.1.5` | 8.1.6 | `lib/main.dart`, `lib/bloc/scan_bloc.dart`, `lib/ui/scan_page.dart`, `lib/widgets/scan_widgets.dart` | Bloc state management (`BlocProvider`, `BlocBuilder`, `BlocConsumer`, `context.read<ScanBloc>()`) |
| `bloc` | transitive via flutter_bloc | 8.1.4 | - | Core bloc implementation |
| `equatable` | `^2.0.5` | 2.1.0 | `lib/bloc/scan_bloc.dart` (part files), `lib/models/courier_label.dart` | Value equality for events, states, and models via `props` |
| `image_picker` | `^1.0.7` | 1.2.4 | `lib/bloc/scan_bloc.dart`, `lib/widgets/scan_widgets.dart` | Camera/gallery image selection (`ImagePicker.pickImage`, `ImageSource`) |
| `google_mlkit_text_recognition` | `^1.0.3` | 1.0.3 | `lib/services/ocr_service.dart` | On-device OCR (`TextRecognizer`, Latin script) |
| `google_mlkit_barcode_scanning` | `^1.0.3` | 1.0.3 | `lib/services/ocr_service.dart` | On-device barcode/QR scanning (`BarcodeScanner`) |
| `google_fonts` | `^6.2.1` | 6.3.3 | `lib/theme/app_theme.dart` | Runtime font loading (Roboto TextTheme, Roboto Mono) |
| `share_plus` | `^13.3.1` | 13.3.1 | `lib/widgets/scan_widgets.dart` | Share label summary text (`SharePlus.instance.share(ShareParams(...))`) |
| `cupertino_icons` | `^1.0.8` | 1.0.9 | declared only | Icon font asset; app UI is Material-based |
| `flutter_lints` | `^6.0.0` (dev) | 6.0.0 | `analysis_options.yaml` | Lint rule set (`package:flutter_lints/flutter.yaml`) |

## 2. Platform plugin implementations (from `.flutter-plugins-dependencies`)

These are distributed with the direct packages above and registered per
platform by the Flutter tool. They are not imported by app code directly.

| Plugin | Android | iOS | Web | Linux | macOS | Windows |
| --- | --- | --- | --- | --- | --- | --- |
| `google_mlkit_text_recognition` | yes | yes | no plugin registered | no | no | no |
| `google_mlkit_barcode_scanning` | yes | yes | no plugin registered | no | no | no |
| `google_mlkit_commons` | yes | yes | - | - | - | - |
| `image_picker_android` | yes | - | - | - | - | - |
| `image_picker_ios` | - | yes | - | - | - | - |
| `image_picker_for_web` | - | - | yes | - | - | - |
| `image_picker_linux` (+ `file_selector_linux`) | - | - | - | yes | - | - |
| `image_picker_macos` (+ `file_selector_macos`) | - | - | - | - | yes | - |
| `image_picker_windows` (+ `file_selector_windows`) | - | - | - | - | - | yes |
| `path_provider_*` (android/foundation/linux/windows) | yes | yes | - | yes | yes | yes |
| `flutter_plugin_android_lifecycle` | yes | - | - | - | - | - |
| `jni` / `jni_flutter` | yes | - | - | yes (linux listing) | - | - |

Practical consequence: OCR and barcode scanning only work where ML Kit
plugins are registered (Android, iOS). There is no platform guard in
`OcrService`, so running on web/desktop would fail at scan time - see the
limitation in [FEATURES.md](FEATURES.md).

## 3. Services explicitly NOT integrated

The following are often assumed in Flutter projects but are absent here:

| Service / capability | Status |
| --- | --- |
| Firebase (Auth, Firestore, FCM, Analytics, Crashlytics, Remote Config, App Distribution) | Not integrated - no `firebase_*` packages, no `google-services.json`, no `GoogleService-Info.plist` |
| Supabase | Not integrated |
| Maps | Not integrated |
| Payments / in-app purchases | Not integrated |
| Ads | Not integrated |
| Social login | Not integrated |
| Push notifications (FCM/APNs) | Not integrated |
| Deep links / universal links / app links | Not configured - no intent-filter beyond `MAIN/LAUNCHER` in `android/app/src/main/AndroidManifest.xml`, no associated-domains entitlement on iOS |
| Cloud storage | Not integrated |
| Email/SMS/webhook services | Not integrated |
| Remote (REST/GraphQL/gRPC/WebSocket) API | Not integrated - no network client in app code |
| Analytics / crash reporting (Sentry etc.) | Not integrated |

## 4. Google ML Kit integration detail

- Entry point: `lib/services/ocr_service.dart`, class `OcrService`.
- Text recognition: `TextRecognizer(script: TextRecognitionScript.latin)`
  (the code contains a comment mentioning Devanagari for Nepali/Hindi labels,
  but the Latin script is what is actually configured).
- Barcode scanning: `BarcodeScanner()` with default formats; results are
  mapped to the app's `ScannedCode(format, value)` model, skipping empty
  values.
- `OcrService.scan(imagePath)` returns an `OcrResult` (text, blocks, codes);
  `ScanBloc.close()` calls `OcrService.dispose()`, which closes both ML Kit
  clients.
- All ML Kit processing is on-device. No image or text leaves the device.

## 5. Image picker integration detail

- `ImagePicker().pickImage(source: ...)` is called in
  `ScanBloc._onRequested` with `ImageSource.camera` or `ImageSource.gallery`
  depending on which button in `SourceButtons` was tapped.
- A `null` result (user cancelled) is a no-op - no state is emitted.
- The picked file path is carried in `ScanLoading` / `ScanSuccess` state and
  rendered by `LabelPreview` via `Image.file(File(path))`.
- Desktop platforms use the `file_selector_*` implementations, so only
  picking (no camera capture) is available there.

## 6. Fonts integration detail

- `google_fonts` loads Roboto and Roboto Mono at runtime from
  `lib/theme/app_theme.dart` (`GoogleFonts.robotoTextTheme`,
  `GoogleFonts.robotoMono`).
- No font files are bundled and no `fonts:` section exists in `pubspec.yaml`.
  First launch therefore needs network access to fetch the fonts (or the
  platform falls back); this is a known offline limitation.

## 7. Native code and platform channels

- No custom platform channels (`MethodChannel` etc.) are defined in `lib/`.
- Native template code only:
  - Android: `android/app/src/main/kotlin/com/example/tag_reader/MainActivity.kt`
    (`FlutterActivity`).
  - iOS: `ios/Runner/AppDelegate.swift`, `ios/Runner/SceneDelegate.swift`,
    `ios/Runner/GeneratedPluginRegistrant.*`.
  - macOS: `macos/Runner/AppDelegate.swift`, `macos/Runner/MainFlutterWindow.swift`.
- Plugin registration files (`GeneratedPluginRegistrant.java/.m/.swift/.cc`)
  are generated by the Flutter tool - do not edit by hand.

## 8. Per-platform configuration summary

| Area | Android | iOS | Web | Desktop |
| --- | --- | --- | --- | --- |
| App ID | `com.example.tag_reader` (`android/app/build.gradle.kts`) | `com.example.tagReader` (bundle ID, Xcode project) | `tag_reader` (`web/manifest.json`) | `tag_reader` (Linux `APPLICATION_ID` is `com.example.tag_reader`) |
| Min OS | Flutter default (`flutter.minSdkVersion`) | iOS 13.0 deployment target | - | - |
| Permissions declared | `INTERNET` in debug manifest only | **Gap**: no camera/photo-library usage descriptions in `Info.plist` | - | - |
| Signing | Release currently uses the **debug** signing config (template TODO) | Automatic signing style in test target; distribution signing not configured | - | - |
| Podfile | n/a | **None present** - plugin integration is via the Flutter-generated ephemeral Swift package | - | - |

## 9. Integration security

- No API keys, tokens, client secrets, or certificates are stored in this
  repository. Do not add any without a secrets-management decision recorded
  in [AUTH.md](AUTH.md) / [API.md](API.md).
- `android/local.properties` (SDK paths) is machine-specific and must stay
  out of version control / shared archives.
- Clipboard exposure of parsed label JSON is the main data-egress path today
  (see [AUTH.md](AUTH.md) section 7).

## 10. Related documents

- [ARCHITECTURE.md](ARCHITECTURE.md) - how plugins sit behind blocs/services
- [SETUP.md](SETUP.md) - installing plugins (`flutter pub get`) and per-platform prerequisites
- [API.md](API.md) - the local parsing contract that replaces a remote API today
