# DEBUGGING - Debugging Guide and Troubleshooting

> Status: documentation of the current implementation, including the two
> defects that were found and fixed while writing this documentation set
> (broken relative imports, stale template test), so they are not regressed.

## 1. Tools

- **Flutter DevTools** (2.57.0 with the installed Flutter 3.44.0): Widget
  Inspector, Performance, Memory, Network, and Logging views. Launch with
  `flutter pub global activate devtools` / `dart devtools`, or from the IDE.
- **IDE debugger**: breakpoints in blocs/services are the fastest way to
  inspect event flow through `ScanBloc._onRequested`.
- `flutter doctor -v` for toolchain problems.

## 2. First commands when something is wrong

```bash
flutter pub get
flutter analyze     # currently: No issues found!
flutter test        # currently: 7 tests pass
flutter doctor -v
```

## 3. Known defects found and fixed (2026-12-08)

### 3.1 Broken relative imports - `uri_does_not_exist`

`flutter analyze` initially reported 20 issues, dominated by:

```
error - Target of URI doesn't exist: 'widgets/scan_widgets.dart'
        - lib/ui/scan_page.dart:9:8 - uri_does_not_exist
```

Cause: `lib/ui/scan_page.dart` imported `'widgets/scan_widgets.dart'` (path
only valid from `lib/`), and `lib/widgets/scan_widgets.dart` imported its
siblings via `'../../bloc/scan_bloc.dart'` (one level too many; it also made
its own imports unresolved).

Fix applied (import paths only, no behavior change):

- `lib/ui/scan_page.dart`: `'widgets/scan_widgets.dart'` ->
  `'../widgets/scan_widgets.dart'`
- `lib/widgets/scan_widgets.dart`: `'../../bloc/...'` ->
  `'../bloc/scan_bloc.dart'`, `'../models/courier_label.dart'`,
  `'../theme/app_theme.dart'`
- Doc comment `"No <tag> info found..."` reworded to avoid the
  `unintended_html_in_doc_comment` info lint.

Rule of thumb: from `lib/ui/` or `lib/widgets/`, sibling top-level folders
are reached with a single `../`.

### 3.2 Stale template test - `MyApp` not found

```
error - The name 'MyApp' isn't a class - test/widget_test.dart:16:35
```

Cause: the generated counter-app test referenced `MyApp`, but the app root
widget is `CourierOcrApp` in `lib/main.dart` and there is no counter.

Fix applied: replaced with 7 unit tests for `LabelParser` (see
[TESTING.md](TESTING.md)). Result: `flutter test` passes, `flutter analyze`
reports no issues.

## 4. Common Flutter runtime errors and where they bite here

| Error | Likely cause in this app | Fix / check |
| --- | --- | --- |
| `RenderFlex overflowed` | `SourceButtons` row, tab bar row with long tab names, `KeyValueRow` with a very long value | The row uses `Expanded` + 12px gap; tab bar is scrollable. If a long unbroken tracking string overflows a chip, check `FieldsView` (`TextOverflow.ellipsis` is already set on chip labels) |
| `setState() called after dispose()` | Not currently present (no `StatefulWidget` in `lib/`), but watch for it if `ScanPage` becomes stateful | Guard async callbacks with `mounted` |
| `Null check operator used on a null value` | Possible in `SummaryTab`/`PartyTab` map lookups: `kTabIcons['Sender']!`, `kTabIcons['Other']!`, `context.success` extension (`Theme.of(this).extension<SuccessColors>()!`) | Ensure the widget is under `MaterialApp` with `AppTheme` (extensions registered) and that every tab in `kResultTabs` has an icon in `kTabIcons` |
| `Bad state: No element` / `StateError` from `firstWhere` | `SummaryTab` iterates `label.groups.where(...)` (safe); `_group()` in `_ResultView` returns `null` when missing (safe). Tests use `firstWhere` and will throw if a group is absent - wrap with `orElse` when extending tests | Prefer the existing loop-return-null pattern (`_group()` in `scan_page.dart`) for optional lookups in app code |
| Platform channel errors from ML Kit | Running on web/desktop where ML Kit plugins are not registered, or a missing file path | See section 7 |
| `BuildContext` used across async gaps | `copyToClipboard(context, ...)` is called from tap handlers (synchronous) - safe today. If you add copy-after-await, capture `ScaffoldMessenger` first or check `context.mounted` | Standard mounted-check pattern |
| `Image.file` fails / blank preview | Picked file deleted/moved by the OS temp cleaner between pick and preview, or a very large image exhausting memory in `BoxFit.cover` at fixed heights (200 loading / 160 result) | Verify the path exists at debug time; consider `cacheWidth` if large photos become a problem |

## 5. Logging strategy

- The app has **no logging** today: no `debugPrint`, no `log()`, no logger
  package, no Crashlytics/Sentry. Failures surface only as user-facing
  SnackBars (`ScanFailure` messages).
- When debugging locally, prefer breakpoints and the DevTools Logging view
  over adding prints. If structured logging is added later, keep label
  contents (names, phones, emails, addresses) out of log output - they are
  personal data.

## 6. Android debugging

- Logcat: `flutter logs` or Android Studio's Logcat. Plugin errors from
  `image_picker`/ML Kit appear with their plugin tags.
- Gradle: versions are pinned in `android/settings.gradle.kts`
  (Android Gradle Plugin 9.0.1, Kotlin Android plugin 2.3.20, Flutter Gradle
  plugin loader 1.0.0) with Java 17 compatibility in
  `android/app/build.gradle.kts` (`VERSION_17`, `JvmTarget.JVM_17`).
  `android/gradle.properties` sets `-Xmx3g` heap / `1g` metaspace (sized for
  an 8 GB machine), enables `org.gradle.caching`/`org.gradle.parallel` with
  `org.gradle.workers.max=2`, and carries `android.useAndroidX=true` plus the
  template flags `android.newDsl=false`, `android.builtInKotlin=false` - do not
  flip these without a documented reason.
- Run **one** Gradle build at a time per project. Builds from Android Studio
  and a terminal `flutter run`/`flutter build` at the same time produce
  `Timeout waiting to lock file hash cache (... fileHashes.lock)` or
  `Gradle build daemon has been stopped: stop command received`. Kill the extra
  build, then `android\gradlew.bat --stop`.
- `lintVitalRelease` is disabled (`lint { checkReleaseBuilds = false }` in
  `android/app/build.gradle.kts`) because it dominated release build time.
  Run `android\gradlew.bat lint` explicitly before publishing.
- Release builds only need one AOT architecture on an arm64 test device:
  `flutter build apk --release --target-platform android-arm64`. Without the
  flag Flutter compiles Dart for `armeabi-v7a`, `arm64-v8a` and `x86_64` even
  though the APK only packages `arm64-v8a`.
- Debug builds only compile the `arm64-v8a` ABI (`ndk.abiFilters` in
  `android/app/build.gradle.kts`, kept in place by
  `disable-abi-filtering=true` in `android/gradle.properties`). `package:jni`
  (pulled in transitively) otherwise runs a full CMake configure + compile for
  `arm64-v8a`, `armeabi-v7a` and `x86_64`, which dominates cold build time.
  Add `"x86_64"` back to `abiFilters` only when you need an emulator.
- `configureCMakeDebug[...]` fails with
  `java.nio.file.FileSystemException: ... being used by another process` when
  a second Gradle build (Android Studio + a terminal `flutter run`) or an
  antivirus scan touches `build/.cxx`. Stop the other build, run
  `android\gradlew.bat --stop`, then delete `build/.cxx`. The path is longer
  than Windows' 260-character limit, so plain `Remove-Item` fails - use
  `cmd /c rmdir /s /q "\\?\C:\...\build"` or `flutter clean`.
- `flutter.sdk not set in local.properties`: `android/settings.gradle.kts`
  reads `flutter.sdk` from `android/local.properties` and fails fast if it is
  missing. Fix the path to your Flutter SDK (currently `C:\flutter` on the
  dev machine).
- SDK licenses: `flutter doctor --android-licenses`.

## 7. iOS debugging

- Open `ios/Runner.xcodeproj` / `ios/Runner.xcworkspace` in Xcode; check the
  Runner scheme and signing identity.
- There is **no `Podfile`** in `ios/`. Plugin integration is generated by the
  Flutter tool (ephemeral Swift package under `ios/Flutter/ephemeral/`). If a
  future Flutter/plugin version requires CocoaPods, run `pod install` from
  `ios/` after the tool generates the Podfile - and document the change here.
- **Known gap**: `ios/Runner/Info.plist` has no
  `NSCameraUsageDescription` / `NSPhotoLibraryUsageDescription`, so camera
  and gallery access will be denied/crash on a real device until added.
- Bundle ID is `com.example.tagReader` (deployment target iOS 13.0 from the
  Xcode project). Change it before any distribution (see
  [RELEASE.md](RELEASE.md)).

## 8. OCR / parser debugging

1. Reproduce with text first: feed sample OCR text to `LabelParser.parse`
   (exactly what `test/widget_test.dart` does) - no device needed.
2. If parsing is correct on text but wrong on device, the problem is the
   image/ML Kit side: check the "Raw text" tab on device, then lighting,
   angle, focus, and resolution of the photo.
3. Sender/receiver splitting is keyword-based (sender keywords include
   `ship from`, `sold by`, `RTO`; receiver keywords include `ship to`,
   `deliver to`, `bill to`). A label without those headers falls back to
   address-block position (first block sender, second receiver).
4. Script limitation: `TextRecognizer` is Latin-script only in
   `OcrService` (`TextRecognitionScript.latin`) despite a code comment
   mentioning Devanagari. Nepali/Hindi label text is therefore a known
   failure mode, not a regression.
5. QR decoding tries, in order: JSON object, URL (+ query params, last path
   segment as "Path ID"), then `key:value|key=value` pairs.

## 9. State-management debugging

- `ScanBloc` has exactly 2 events (`ScanRequested`, `ScanReset`) and 4 states
  (`ScanInitial`, `ScanLoading`, `ScanSuccess`, `ScanFailure`). If the UI
  does not update, first confirm which state the bloc is in (breakpoint in
  `_onRequested`, or DevTools).
- `ScanReset` currently has **no UI trigger** - if you are "stuck" on a
  result screen, that is expected behavior today, not a bug.
- `_ResultView` is keyed by `ValueKey(state.imagePath)`, so a new scan resets
  the selected tab. Identical image paths (re-picking the same file) will not
  reset the tab.

## 10. Performance troubleshooting

- Jank/rebuilds: the page is a single `BlocConsumer`. `_ResultView` declares
  all 14 tab bodies in a `TabBarView` (PageView-based, so nearby pages are
  built/cached eagerly by the framework). If profiling shows cost there,
  consider lazy tab construction - record any change in
  [DESIGN.md](DESIGN.md).
- Memory: `Image.file` at full resolution inside fixed-height previews.
  ML Kit clients are closed in `ScanBloc.close()` via
  `OcrService.dispose()` - if you create recognizers elsewhere, close them too.
- Startup: `google_fonts` fetches fonts over the network on first use; on an
  offline first launch expect fallback fonts and possible layout shift.

## 11. Network/API and local-database debugging (not applicable today)

- **Network/API:** there is no app network layer (see docs/API.md), so the
  DevTools Network view will only ever show the `google_fonts` font download.
  A "network failure" during scanning therefore almost certainly means an
  ML Kit/platform problem (section 8), not an API problem.
- **Local database:** there is no database to inspect (see docs/DATABASE.md).
  To inspect the current data at runtime, break on `LabelParser.parse` or
  print the `CourierLabel` from the "Raw text" tab / debug console — keep
  real label contents out of shared logs.

## 12. Release-build-only issues

- Android release currently signs with the **debug** key
  (`signingConfig = signingConfigs.getByName("debug")` in
  `android/app/build.gradle.kts`, with a template TODO). A store-uploaded
  build made this way will be rejected/mis-signed - see [RELEASE.md](RELEASE.md).
- No `--obfuscate`/`--split-debug-info` build is documented today; if added,
  keep the symbol/output mapping files (`app.*.symbols`, `app.*.map.json` are
  already gitignored) for crash de-obfuscation.
- ProGuard/R8: `android/app/proguard-rules.pro` holds the app's keep rules.
  The Flutter Gradle plugin enables `isMinifyEnabled` and
  `isShrinkResources` for every **release** build (`FlutterPlugin.kt`), which
  is why release-only R8 breakage never shows up in debug. Do not add broad
  keep rules without a failing case.
- **Fixed 2026-12-11 - release APK stopped reading labels ("no text
  found", no crash).** R8 stripped the no-argument constructors of ML Kit's
  component registrars. ML Kit lists them in `AndroidManifest.xml`
  (`com.google.firebase.components:com.google.mlkit.vision.text.internal.TextRegistrar`,
  `...BarcodeRegistrar`, `...CommonComponentRegistrar`,
  `...VisionCommonRegistrar`) and `ComponentDiscovery` instantiates them
  reflectively, so nothing in the bytecode references `<init>()`. Logcat on a
  release install showed:
  `W ComponentDiscovery: Could not instantiate
  com.google.mlkit.vision.text.internal.TextRegistrar` /
  `Caused by: java.lang.NoSuchMethodException: ...TextRegistrar.<init> []`.
  With no registrar registered, `TextRecognizer` and `BarcodeScanner` never
  produce results, so `OcrService.scan()` returns empty text and the bloc
  emits `ScanFailure` (or nothing is detected at all).
  Fix: keep rules in `android/app/proguard-rules.pro`
  (`-keep class * implements com.google.firebase.components.ComponentRegistrar { <init>(); }`
  plus `-keep` for `com.google.mlkit.**` and
  `com.google.android.gms.internal.mlkit_**` / `...mlkit_vision_**`).
  Verification: `flutter build apk --release`, install, launch, then
  `adb logcat -d | findstr ComponentDiscovery` - there must be no
  "Could not instantiate" lines, and a gallery scan must return text.

## 13. Related documents

- [TESTING.md](TESTING.md) - verified analyze/test baseline
- [SETUP.md](SETUP.md) - toolchain and `local.properties` setup
- [RELEASE.md](RELEASE.md) - signing and store blockers
