# DATABASE — Local & Remote Data Storage

> Status: documentation of the current implementation. No database or local
> storage technology is currently used.

## 1. Summary

| Concern | Current state |
| --- | --- |
| Local database (SQLite/Drift/Hive/Isar) | **Not used** |
| Key-value storage (SharedPreferences) | **Not used** |
| Secure storage (Keychain/Keystore wrapper) | **Not used** |
| Remote database / backend | **Not used** |
| Caching | **None** (scan results live in memory for the session) |
| Code generation for models | **None** (manual `toJson()` methods) |

The app's only "data storage" is in memory: a `ScanBloc` holds the current
`ScanState`, and a successful scan holds a `CourierLabel` in the `ScanSuccess`
state until the app is closed or a new scan/reset occurs.

### Remote data sources

**None.** There is no remote database (no Firestore, Supabase/Realtime,
Postgres, or custom backend), no sync, and no server-side cache. The only
network-adjacent feature is runtime font downloading via `google_fonts`,
which stores nothing (see docs/INTEGRATIONS.md §6).

## 2. Data models (in `lib/models/courier_label.dart`)

### `ScannedCode`

| Field | Type | Notes |
| --- | --- | --- |
| `format` | `String` | ML Kit barcode format name, e.g. `qrCode`, `code128`. |
| `value` | `String` | Raw code payload (`rawValue` from ML Kit). |
| `isQr` | getter `bool` | `format.toLowerCase().contains('qr')`. |

### `Party`

| Field | Type | Notes |
| --- | --- | --- |
| `name` | `String?` | First section line containing no digit; if none, the first collected address line is promoted to name (`_party` in `label_parser.dart`). |
| `phones` | `List<String>` | Phone numbers found in the section. |
| `email` | `String?` | First email match. |
| `address` | `String` | Remaining lines joined with `, `. |
| `postalCode` | `String?` | First 5–6 digit number. |
| `gstin` | `String?` | GST identification number. |

`Party.isEmpty` is true when name, phones, email and address are empty.
`Party.toJson()` returns all six fields as a `Map<String, dynamic>`.

### `TagGroup`

| Field | Type | Notes |
| --- | --- | --- |
| `title` | `String` | Tag name (Tracking, Parcel, …, Other). |
| `fields` | `Map<String, List<String>>` | Field name to extracted values. |

`TagGroup.found` is true when `fields.isNotEmpty`.

### `CourierLabel`

| Field | Type | Notes |
| --- | --- | --- |
| `sender` | `Party` | Parsed sender party. |
| `receiver` | `Party` | Parsed receiver party. |
| `groups` | `List<TagGroup>` | Tag groups (Tracking … Other). |
| `rawText` | `String` | Complete OCR output (also shown in the Raw text tab). |

Getters/methods:

- `coverage`: `Map<String, bool>` with the 12 tag names from `kTagOrder`
  (`Sender`, `Receiver`, `Tracking`, `Parcel`, `Delivery`, `Pickup`, `COD`,
  `Return`, `Express`, `Fragile`, `QR`, `Barcode`), driven by
  `!sender.isEmpty`, `!receiver.isEmpty` and `group.found`.
- `toJson()`: `sender` and `receiver` maps plus one lower-cased key per found
  group mapped to its fields. Note: `rawText` is **not** included in `toJson()`
  output — the exported JSON has no raw OCR text field.

Note: `coverage` includes only the 12 tags in `kTagOrder`; the `Other` group
is shown separately in the Summary tab.

### `OcrResult` (transfer model, `lib/services/ocr_service.dart`)

Not one of the `lib/models/` classes, but it is the only other data shape in
the pipeline — the hand-off from OCR to parser. It is never persisted.

| Field | Type | Notes |
| --- | --- | --- |
| `text` | `String` | Full recognized text (`RecognizedText.text`). |
| `blocks` | `List<String>` | Per-block texts (`text.blocks.map((b) => b.text)`); used as the sender/receiver fallback. |
| `codes` | `List<ScannedCode>` | Non-empty ML Kit barcode/QR results. |

### In-memory state schema (`ScanState`, `lib/bloc/scan_state.dart`)

These are the only fields held between scans; none is written to disk:

| State | Fields | Lifetime |
| --- | --- | --- |
| `ScanInitial` | — | At launch and after `ScanReset` |
| `ScanLoading` | `imagePath: String` | While OCR runs |
| `ScanSuccess` | `imagePath: String`, `label: CourierLabel` | Until the next scan/reset or app exit |
| `ScanFailure` | `message: String` | `ScanPage._body` falls through to the hint body for this state, and the `message` is shown once as a SnackBar by the `BlocConsumer` listener |

There are no primary/foreign keys anywhere because there is no database —
relationships exist only as object references (`CourierLabel.sender`, etc.).

## 3. Entity relationship diagram (logical, in-memory)

```mermaid
erDiagram
    COURIER_LABEL {
        string sender
        string receiver
        list groups
        string rawText
    }
    PARTY {
        string name
        list phones
        string email
        string address
        string postalCode
        string gstin
    }
    TAG_GROUP {
        string title
        map fields
    }
    SCANNED_CODE {
        string format
        string value
    }
    COURIER_LABEL ||--|| PARTY : "has sender"
    COURIER_LABEL ||--|| PARTY : "has receiver"
    COURIER_LABEL ||--o{ TAG_GROUP : "contains"
    SCANNED_CODE ||--o{ TAG_GROUP : "provides QR/Barcode fields"
```

`ScannedCode` is created in `lib/services/ocr_service.dart` from ML Kit
results and is consumed by `LabelParser` but is not retained on
`CourierLabel` (it is represented through the QR/Barcode tag fields and
`rawText`).

## 4. Data flow (no persistence)

```mermaid
flowchart LR
    Image[Image file from image_picker] --> Ocr[OcrService: text + codes]
    Ocr --> Parser[LabelParser.parse]
    Parser --> Model[CourierLabel]
    Model --> State[ScanSuccess state in memory]
    State --> UI[Result tabs]
    UI --> Json[CourierLabel.toJson -> clipboard]
```

## 5. Serialization / code generation

- Models are hand-written and immutable (`final` fields, `const`
  constructors) and use `Equatable` for value equality.
- No `json_serializable`, `freezed`, `build_runner`, or `injectable`.
- `toJson()` exists only for `Party` and `CourierLabel`; there is no `fromJson`.

## 6. Caching and offline-first strategy

- No caching layer. Each scan re-runs OCR on the picked file.
- Because there is no backend, the app is effectively offline-only for OCR
  (ML Kit models are on-device).
- No sync or conflict resolution exists.

## 7. Migration / versioning

Not applicable: no local database schema and no persisted model version exist.
If persistence is introduced, add a versioned schema (for Drift: migration
callbacks; for Hive: `version`/`migrationStrategy`) and document it here.

## 8. Data privacy and security

- No user data is written to disk, databases or remote services by the current
  code. The selected image lives at the path provided by `image_picker`; the
  app never copies, moves, or deletes that file (its lifecycle is managed by
  the OS/plugin temp storage).
- No encryption, backup/restore or data deletion flows exist. The only
  user-controlled export is manual: "Copy as JSON" / tap-to-copy writes the
  parsed label to the system clipboard — there is no in-app backup, restore,
  history, or wipe.
- Model classes include personally identifiable information (names, phones,
  email, addresses, GSTIN, PAN) in memory; the "Copy as JSON" action may copy
  that data to the system clipboard.
