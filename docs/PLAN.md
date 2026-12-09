# PLAN — Development Roadmap and Task Breakdown

> Status: All items below are **planned unless explicitly marked complete**.
> This plan is based on the current prototype (version `1.0.0+1`).

## 1. Current implementation status

| Area | Status | Evidence |
| --- | --- | --- |
| Scan screen (camera / gallery) | ✅ Complete | `lib/ui/scan_page.dart`, `lib/widgets/scan_widgets.dart` (`SourceButtons`) |
| ScanBloc + states/events | ✅ Complete | `lib/bloc/scan_bloc.dart`, `scan_event.dart`, `scan_state.dart` |
| ML Kit OCR + barcode/QR scanning | ✅ Complete | `lib/services/ocr_service.dart` |
| Label parsing to 12 tags | ✅ Complete | `lib/services/label_parser.dart` |
| Result tabs, copy actions, summary chips | ✅ Complete | `lib/ui/scan_page.dart`, `lib/widgets/scan_widgets.dart` |
| Light/dark Material 3 theme | ✅ Complete | `lib/theme/app_theme.dart` |
| Unit tests for parser | ✅ Complete (basic) | `test/widget_test.dart` (7 tests pass) |
| `flutter analyze` clean | ✅ Complete | After fixing import paths in `lib/ui/scan_page.dart` and `lib/widgets/scan_widgets.dart` |
| Widget / golden / integration tests | ⬜ Not started | No such tests exist |
| Local persistence / scan history | ⬜ Not started | No storage packages used |
| API / backend | ⬜ Not started | No HTTP client in app code |
| Authentication / authorization | ⬜ Not started | No auth code |
| Push notifications / deep links | ⬜ Not started | — |
| Localization | ⬜ Not started | No `intl` dependency |
| Crash/analytics reporting | ⬜ Not started | — |
| CI/CD | ⬜ Not started | No CI files found |
| Android release signing | ⚠️ Placeholder | Release uses debug signing config |
| iOS privacy usage descriptions | ⚠️ Gap | No camera/photo library usage keys in `Info.plist` |

## 2. Roadmap phases

### Phase 0 — Stabilization (mostly complete; two high items remain)

| Task | Priority | Depends on | Notes |
| --- | --- | --- | --- |
| Fix relative imports in `lib/ui/scan_page.dart` and `lib/widgets/scan_widgets.dart` | High | — | ✅ Done: `flutter analyze` is clean. |
| Replace the stale template counter test with real parser tests | High | — | ✅ Done: `flutter test` passes (7 tests). |
| Document the project (this docs set) | High | Phase 0 code fixes | ✅ Done. |
| Add iOS `NSCameraUsageDescription` / `NSPhotoLibraryUsageDescription` | High | — | Needed for camera/gallery on iOS. |
| Decide Android camera-permission posture | Medium | — | Currently `CAMERA` is not declared in the app manifest, so `image_picker`'s runtime-permission request path stays off (capture delegates to the system camera flow); declaring it would make the plugin request `CAMERA` at runtime (see docs/FEATURES.md §4). |
| Replace Android debug release signing with a real keystore config | High | Store account | Use `--dart-define`/env vars for secrets. |

### Phase 1 — Alpha (planned)

| Task | Priority | Depends on |
| --- | --- | --- |
| Add widget tests for `ScanPage` states (initial/loading/success/failure) | High | Inject fake `OcrService` / `ImagePicker` |
| Add tests for `label_parser` edge cases (malformed QR, missing headers) | High | — |
| Add `ScanReset` UI action (the event exists but no UI dispatches it) | Medium | — |
| Add named routing / go_router scaffolding | Medium | Decision in docs/ARCHITECTURE.md |
| Add Devanagari OCR script option (e.g. locale-aware recognizer selection) | Medium | Device testing |

### Phase 2 — Beta (planned)

| Task | Priority | Depends on |
| --- | --- | --- |
| Local persistence for scan history (Drift/Hive/Isar decision needed) | Medium | Phase 1 |
| Localization with `intl` (English + Nepali initially) | Medium | Phase 1 |
| Crash/error reporting (Sentry/Crashlytics) | Medium | Secrets/config setup |
| CI pipeline (`flutter analyze`, `flutter test`, builds) | High | Repo initialized in Git |
| Performance profiling (DevTools) and app size review | Medium | Phase 1 |

### Phase 3 — Store release (planned)

| Task | Priority | Depends on |
| --- | --- | --- |
| App icons/splash/store assets finalized | High | Design decisions |
| Android signing + AAB upload to Play Console | High | Keystore setup |
| iOS distribution certificate + App Store Connect/TestFlight | High | Apple Developer account |
| Release checklist execution (docs/RELEASE.md) | High | All above |

## 3. Milestones

- **M1 Alpha:** all Phase 0 + Phase 1 items complete; parser and UI covered by
  tests; iOS permissions fixed.
- **M2 Beta:** Phase 2 complete; internal distribution via TestFlight / Play
  internal testing.
- **M3 Release:** Phase 3 complete; first production release.

No dates have been set.

## 4. Technical debt / refactoring tasks

1. **Parser is one large static file** (`lib/services/label_parser.dart`): split
   into per-tag parsers or a class hierarchy when adding more tags.
2. **No repository abstraction**: services are used directly by the bloc.
   Consider interfaces if backend/persistence is added.
3. **Stale template metadata**: `pubspec.yaml` description is still
   "A new Flutter project."; `web/index.html` and `web/manifest.json` also
   carry template descriptions.
4. **No asset/font declarations** in `pubspec.yaml`; fonts come from
   `google_fonts` at runtime (network dependency on first use).
5. **Error messages expose raw exceptions** (`'Scan failed: $e'`): replace with
   localized, user-friendly messages.
6. **No test matrix / device testing**: add manual QA checklist.
7. **`ScanReset` is unused**: wire it to a UI action or remove it.
8. **Android release signing uses debug credentials**: fix before release.
9. **No image down-scaling**: picked photos are previewed at full resolution
   (`Image.file`, fixed preview heights with `BoxFit.cover`) and handed to ML
   Kit as-is; add `cacheWidth`/pre-resize if large photos cause memory jank
   on low-end devices (see docs/DEBUGGING.md §10).

## 5. Future development tasks (not committed)

- Backend upload of parsed labels, user accounts and history sync.
- Deep links to open specific labels.
- Push notifications for delivery status.
- Support for additional OCR scripts and carrier-specific templates.
- Golden tests for the design system.

See docs/FEATURES.md for the feature inventory and docs/RELEASE.md for the
release process.
