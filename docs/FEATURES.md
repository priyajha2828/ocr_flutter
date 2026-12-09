# FEATURES — Feature Inventory

> Status: based on actual source code. "Planned" items are not implemented.

## 1. Feature inventory by module / screen

There is one screen (`ScanPage`) and six code modules.

| # | Feature | Module / file(s) | Status | Dependencies |
| --- | --- | --- | --- | --- |
| F-01 | App entry + root bloc provider + MaterialApp | `lib/main.dart` | ✅ Complete | flutter_bloc, AppTheme, ScanPage |
| F-02 | Camera / gallery image selection | `lib/widgets/scan_widgets.dart` (`SourceButtons`), `lib/bloc/scan_bloc.dart` (`ScanRequested`) | ✅ Complete | image_picker |
| F-03 | Image preview | `lib/widgets/scan_widgets.dart` (`LabelPreview`) | ✅ Complete | dart:io `File`, Image.file |
| F-04 | Loading state with progress | `lib/ui/scan_page.dart` (`_body`), `lib/bloc/scan_state.dart` (`ScanLoading`) | ✅ Complete | Flutter widgets |
| F-05 | OCR text extraction | `lib/services/ocr_service.dart` (`OcrService.scan`) | ✅ Complete | google_mlkit_text_recognition |
| F-06 | Barcode / QR scanning | `lib/services/ocr_service.dart`, `lib/models/courier_label.dart` (`ScannedCode`) | ✅ Complete | google_mlkit_barcode_scanning |
| F-07 | Label parsing into tags | `lib/services/label_parser.dart` (`LabelParser.parse`) | ✅ Complete | CourierLabel model |
| F-08 | Summary tab (tag coverage, chips, progress) | `lib/widgets/scan_widgets.dart` (`SummaryTab`) | ✅ Complete | `courier_label.coverage`, `kResultTabs` |
| F-09 | Sender / Receiver tabs | `lib/widgets/scan_widgets.dart` (`PartyTab`) | ✅ Complete | Party model |
| F-10 | Tag tabs (Tracking, Parcel, Delivery, Pickup, COD, Return, Express, Fragile, QR, Barcode) | `lib/widgets/scan_widgets.dart` (`GroupTab`) | ✅ Complete | TagGroup model |
| F-11 | Raw OCR text tab | `lib/widgets/scan_widgets.dart` (`RawTextTab`) | ✅ Complete | `AppText.mono`, SelectableText |
| F-12 | Copy value / copy JSON | `lib/ui/scan_page.dart` (AppBar action), `lib/widgets/scan_widgets.dart` (`copyToClipboard`, `FieldsView`, `KeyValueRow`) | ✅ Complete | Clipboard, `CourierLabel.toJson` |
| F-13 | Failure feedback (SnackBar) | `lib/ui/scan_page.dart` (`BlocConsumer.listener`) | ✅ Complete | `ScanFailure` state |
| F-14 | Light / dark / system theme | `lib/theme/app_theme.dart`, `lib/main.dart` | ✅ Complete | Material 3, google_fonts |
| F-15 | Reset scan (`ScanReset`) | `lib/bloc/scan_bloc.dart` | ⚠️ Event exists, no UI dispatch | — |
| F-16 | Unit tests for parser | `test/widget_test.dart` | ✅ Complete (basic) | flutter_test |

## 2. Tag extraction details (F-07)

`LabelParser` produces these groups (in order):

| Group | Example fields |
| --- | --- |
| Tracking | Tracking Number (AWB), Shipment ID, Order ID, Invoice No, Reference No, Carrier |
| Parcel | Parcel ID, Weight, Size (L x W x H), Size, Pieces, Declared Value, Contents |
| Delivery | Delivery Address, Postal Code, Delivery Instructions, Landmark, Expected Delivery |
| Pickup | Pickup Location, Pickup Contact, Pickup Time |
| COD | COD Amount, Payment Mode |
| Return | Return Shipment ID, Return Type |
| Express | Service Level, Service Type, Priority Delivery |
| Fragile | Handling, Handling Instructions |
| QR | Encoded Data, Decoded: *key* |
| Barcode | Shipment Identifier (*format*) |
| Other | Date, GSTIN, PAN, Email, Phone, Routing / Sort Code |

## 3. User roles and permissions

- No user accounts, roles or authorization logic exist (no auth code).
- All app features are available to anyone who installs the app.

## 4. Device permissions required

| Permission | Why | Status |
| --- | --- | --- |
| Camera | `ImageSource.camera` via `image_picker` | **Not declared** in the app `AndroidManifest.xml`. The plugin only enters its runtime-permission path when `CAMERA` is present in the merged manifest (`needRequestCameraPermission()` in the plugin's `ImagePickerUtils`); as shipped, capture delegates to the system camera flow. Declare `CAMERA` deliberately (see docs/PLAN.md Phase 0) if in-app permission UX is wanted. |
| Photo library / storage | `ImageSource.gallery` via `image_picker` | Uses the system picker / photo access provided by the plugin per platform; no storage permission is declared in the app manifest. |
| Internet (debug only) | Flutter tooling (hot reload/dev) | Declared in `android/app/src/debug/AndroidManifest.xml`. |

Gap: `ios/Runner/Info.plist` does not contain
`NSCameraUsageDescription` or `NSPhotoLibraryUsageDescription`; add them
before relying on camera/gallery on iOS (see docs/PLAN.md).

## 5. Platform support per feature

The Dart code has no platform branches. Platform support follows plugin
availability, with two code-level caveats: `LabelPreview` uses `dart:io`
`File`/`Image.file` unconditionally (unavailable at runtime on web), and
there is no platform guard around `OcrService`.

| Feature | Android | iOS | Web | Linux | macOS | Windows |
| --- | --- | --- | --- | --- | --- | --- |
| Gallery picking (`image_picker`) | ✅ | ✅ | ✅ plugin registered (file input) | ✅ (file dialog) | ✅ (file dialog) | ✅ (file dialog) |
| Camera capture | ✅ | ✅ | ❌ (plugin has no camera on web) | ❌ | ❌ | ❌ |
| ML Kit OCR / barcode scanning | ✅ | ✅ | ❌ (no plugin registered) | ❌ | ❌ | ❌ |
| Image preview (`LabelPreview`, `File`) | ✅ | ✅ | ❌ `dart:io` unavailable at runtime | ✅ | ✅ | ✅ |
| Theme / initial UI | ✅ | ✅ | ✅ compiles & renders (`flutter build web` verified) | ✅ | ✅ | ✅ |

On platforms without ML Kit support, `OcrService` would fail at runtime
(surfacing as `ScanFailure`); there is no platform guard. This is a known
limitation.

## 6. Completed / in-progress / planned

- **Completed:** F-01..F-14, F-16.
- **Partial:** F-15 (`ScanReset` event exists with no trigger).
- **Planned:** persistence/history, API/backend, auth, localization, push,
  deep links, crash reporting, CI — see docs/PLAN.md.

## 7. Known limitations and bugs

- OCR uses Latin script only (`TextRecognitionScript.latin`); Devanagari /
  Nepali is not enabled despite a code comment mentioning it.
- Regex parsing may mis-split sender/receiver on unusual labels.
- Barcodes/QR payloads are not stored as separate structured fields on
  `CourierLabel`; they survive only as fields of the `QR`/`Barcode` tag
  groups (plus any derived `Tracking` value). `rawText` holds OCR text only,
  not code payloads.
- `ScanFailure('Scan failed: $e')` exposes raw exception text.
- No image cleanup: the picked image path is kept in state for preview and
  never deleted by app code.
- No platform guard for non-ML-Kit platforms.
