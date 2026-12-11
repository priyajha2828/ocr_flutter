# RELEASE - Release and Deployment

> Status: **not store-ready**. This document records the current versioning,
> the verified build configuration, and the blockers that must be cleared
> before a Play Store / App Store submission. Placeholders only - no real
> keystore passwords, certificates, or provisioning secrets belong in this
> repo or in these docs.

## 1. Versioning strategy

- Single source of truth: `version: 1.0.0+1` in `pubspec.yaml`
  (`x.y.z+build`). The `+build` part maps to Android `versionCode` and iOS
  `CFBundleVersion`; `x.y.z` maps to Android `versionName` and iOS
  `CFBundleShortVersionString`.
- Android reads `versionCode = flutter.versionCode` /
  `versionName = flutter.versionName` from the Flutter Gradle plugin
  (`android/app/build.gradle.kts`).
- iOS reads `$(FLUTTER_BUILD_NAME)` / `$(FLUTTER_BUILD_NUMBER)`
  (`ios/Runner/Info.plist`).
- No version bump automation exists. Bump `pubspec.yaml` manually per
  release and increment the build number for every store upload.

## 2. Build flavors and environments

- **None configured.** No `--flavor`, no `productFlavors` in
  `android/app/build.gradle.kts`, no schemes for flavors in Xcode, no
  `--dart-define` usage, no `.env` files.
- There is therefore a single build configuration for debug/profile/release;
  the conventional dev/staging/prod split does not exist:

  | Environment | Exists? | Notes |
  | --- | --- | --- |
  | dev | No (implicit default only) | Plain `flutter run` with no flags |
  | staging | No | Would need a flavor/scheme + separate app/bundle IDs |
  | prod | No (implicit default only) | `flutter build apk/appbundle/ios --release` with the default IDs |

  Introducing flavors is a planned change (see [PLAN.md](PLAN.md)) and must
  be documented here when it lands.

## 3. Android signing and AAB build

Current state (verified in `android/app/build.gradle.kts`):

- `namespace = "com.example.tag_reader"`,
  `applicationId = "com.example.tag_reader"` - **template ID; change before
  publishing** (the TODO comment in the file says the same).
- `compileSdk`/`minSdk`/`targetSdk`/`ndkVersion` all come from Flutter
  defaults (`flutter.compileSdkVersion`, etc.).
- Java/Kotlin target 17.
- **Blocker**: the `release` build type sets
  `signingConfig = signingConfigs.getByName("debug")`, with the template
  comment "TODO: Add your own signing config for the release build. Signing
  with the debug keys for now". A debug-signed AAB cannot be uploaded to
  Google Play as a production release.

Build commands (after signing is fixed):

```bash
flutter build apk --release
flutter build appbundle --release   # produces the .aab for Play Console
```

Keystore handling rules (when introduced):

- Keep the keystore and passwords **outside** the repo (CI secret store or a
  password manager). Reference paths via `key.properties` that is gitignored,
  or via environment variables. Never commit a keystore, a password, or a
  `google-services.json` file.
- Back up the upload key - losing it means requesting a key reset from
  Google Play support.

## 4. iOS certificates, provisioning, and IPA build

Current state (verified in `ios/Runner.xcodeproj/project.pbxproj` and
`ios/Runner/Info.plist`):

- Bundle identifier: `com.example.tagReader` - **template-style ID; change
  before publishing** and register it in the Apple Developer portal.
- Deployment target: iOS 13.0. Swift version 5.0. Automatic signing style is
  used for the test target; distribution signing/provisioning is not
  configured in this repo.
- **Blocker**: `ios/Runner/Info.plist` lacks `NSCameraUsageDescription` and
  `NSPhotoLibraryUsageDescription` - required for the app's core camera and
  gallery features; App Store review will also flag missing usage strings.
- No `Podfile` exists; plugin integration is via the Flutter-generated
  ephemeral Swift package. If CocoaPods becomes necessary, generate it with
  the Flutter tool and commit the decision (see [SETUP.md](SETUP.md)).

Build command (macOS with Xcode):

```bash
flutter build ios --release
flutter build ipa --release   # after distribution signing is configured
```

## 5. Store release processes

### Google Play Console (planned - no account config in repo)

1. Create the app (package `com.example.tag_reader` -> replace with an owned,
   unique application ID first).
2. Upload the release AAB (signed with the upload key, see section 3).
3. Complete store listing (below), content rating, data-safety form
   (declare: photos processed on-device, no data collected/uploaded - update
   if that changes), and target-audience settings.
4. Roll out to internal testing first, then production.

### App Store Connect / TestFlight (planned - macOS + paid Apple account required)

1. Register the (changed) bundle ID, create certificates/provisioning
   profiles, and enable automatic or manual signing in Xcode.
2. Archive and upload via Xcode Organizer or `flutter build ipa`.
3. Complete App Privacy answers (on-device processing; clipboard copies are
   user-initiated), age rating, and review notes noting camera/photo-library
   usage (once the usage strings exist).

## 6. App icons, splash screens, and store assets

- Android launcher icons: default template mipmaps in
  `android/app/src/main/res/mipmap-*/ic_launcher.png`; manifest label is
  `tag_reader`.
- iOS icons: default template `AppIcon.appiconset`; display name "Tag Reader"
  (`CFBundleDisplayName`), bundle name `tag_reader`.
- Launch/splash: default template (`launch_background.xml` + styles.xml on
  Android; `LaunchScreen.storyboard` on iOS). No branded splash exists.
- Web: default template `manifest.json` (name `tag_reader`, theme color
  `#0175C2`) and default icons in `web/icons/`.
- Store listing assets (screenshots, feature graphics) do not exist yet -
  they are a Phase 3 task in [PLAN.md](PLAN.md). No screenshot/golden test
  infrastructure exists to capture them automatically (see
  [TESTING.md](TESTING.md)).

## 7. CI/CD pipelines

- **None present.** No GitHub Actions, Codemagic, Fastlane, GitLab CI, or
  Jenkins files were found in the repository, and the directory is not
  currently a Git repository.
- Minimum pipeline to add later: `flutter pub get` -> `flutter analyze` ->
  `flutter test` -> `flutter build appbundle` (and `flutter build ipa` on a
  macOS runner). Keep signing secrets in the CI secret store only.

## 8. Release checklist

### Pre-release (all must pass)

- [ ] `flutter analyze` - "No issues found!"
- [ ] `flutter test` - all tests pass (currently 7)
- [ ] Android `applicationId` changed from `com.example.tag_reader`
- [ ] iOS bundle ID changed from `com.example.tagReader` and registered
- [ ] iOS camera/photo-library usage descriptions added to `Info.plist`
- [ ] Real Android signing config (no debug signing for release)
- [ ] Final icons, splash, store listing copy and screenshots
- [ ] Version/build bumped in `pubspec.yaml`
- [ ] Manual QA: camera capture, gallery pick, cancelled pick, no-text
      label (Snackbar message), dark mode, copy value, copy JSON
- [ ] Release-only QA: install the **release** APK/AAB build (not debug) and
      scan a label - R8 runs only in release and can break ML Kit
      (`android/app/proguard-rules.pro`); check
      `adb logcat -d | findstr ComponentDiscovery` for
      "Could not instantiate" warnings

### Release mechanics

- [ ] Build AAB / IPA from a clean checkout (`flutter pub get` first)
- [ ] Upload to internal testing (Play) / TestFlight (iOS); smoke-test the
      uploaded build, not just local builds
- [ ] Promote gradually (staged rollout) and monitor for crashes - note:
      no crash reporting is integrated yet, so monitoring is manual until
      then (see [PLAN.md](PLAN.md))

## 9. Rollback and hotfix process

- There is no OTA/remote-config mechanism in the app (no Firebase Remote
  Config, no Shorebird/CodePush). A rollback means halting the staged
  rollout in the store console and shipping a fixed build with a higher
  build number.
- Hotfix flow: branch from the released version code, minimal fix,
  re-run the checklist above, bump build number, expedited review where
  available. Never reuse a build number already uploaded to a store track.

## 10. OTA updates and remote configuration

- **None integrated.** There is no Firebase Remote Config, Shorebird/
  CodePush-style OTA Dart updates, or server-driven config anywhere in
  `pubspec.yaml`/`lib/`. Every fix requires a new store build (§9).
- The only runtime-fetched configuration-like input is fonts via
  `google_fonts` (see docs/INTEGRATIONS.md §6) — not application config.

## 11. Related documents

- [SETUP.md](SETUP.md) - how to build on a dev machine
- [PLAN.md](PLAN.md) - release milestones (M1 alpha / M2 beta / M3 release)
- [DEBUGGING.md](DEBUGGING.md) - release-specific pitfalls (debug signing, obfuscation)
