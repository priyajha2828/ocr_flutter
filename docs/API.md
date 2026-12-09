# API — Local Parsing API Documentation

> Status: documentation of the current implementation. Assumptions and unknowns
> are marked.

## 1. API overview (local parsing, no remote calls)

The `tag_reader` app is fully offline with respect to its own features: it
makes no app/backend network requests. All label data processing happens
on-device after the user picks a photo of a courier/delivery label. The sole
network exception is `google_fonts`, which downloads Roboto/Roboto Mono at
runtime (see docs/INTEGRATIONS.md §6) — no label data is involved.

The processing pipeline is:

```
Image (camera/gallery) → ML Kit OCR → Raw text + barcodes/QR → LabelParser.parse() → CourierLabel
```

There is no server, no API endpoint, no authentication, and no backend
contract. This document describes the **local parsing API** — the single
static method that serves as the app's data-processing interface.

### Network settings (explicitly not applicable)

| Setting | Value today |
| --- | --- |
| Base URLs per environment (dev/staging/prod) | **None** — no environments or flavors exist |
| Authentication headers / token refresh | **None** — no tokens are issued, stored, or sent (see docs/AUTH.md) |
| HTTP status-code handling | **n/a** — no HTTP responses exist; failures are `ScanFailure` states (§6) |
| Timeouts / retry / cancellation | **None** — ML Kit calls are awaited without a timeout, retry, or cancel token; the only cancellation is the user cancelling the image picker, which is a no-op in `ScanBloc` |
| Pagination | **n/a** — one image produces exactly one `CourierLabel` |
| Caching | **None** (see docs/DATABASE.md §6) — each scan re-runs OCR on the picked file |
| Offline handling | Parsing itself is offline by construction; only first-run font downloads (§1) need a connection |

## 2. API client architecture (LabelParser as the parsing layer)

`LabelParser` is the sole parsing layer. It is a class with one public static
method. There are no interfaces, no repository pattern, and no dependency
injection for the parser itself.

The parser sits between the OCR service and the UI:

```
┌─────────────┐
│  ScanPage  │  (UI: camera/gallery picker, tabbed result view)
└──────┬──────┘
┌──────┬──────┐
│  ScanBloc  │  (flutter_bloc: dispatches ScanRequested, emits ScanSuccess/ScanFailure)
└──────┬──────┘
┌──────┬──────┐
│ OcrService │  (wraps Google ML Kit TextRecognizer + BarcodeScanner)
└──────┬──────┘
┌──────┬──────┐
│LabelParser │  (pure Dart, regex-based parsing — the "API")
└──────┬──────┘
┌──────┬──────┐
│CourierLabel│  (Equatable model: sender, receiver, tag groups, rawText)
└─────────────┘
```

`LabelParser` is called from `ScanBloc._onRequested` after `OcrService.scan`
returns raw text and scanned codes. The bloc then emits `ScanSuccess` with the
resulting `CourierLabel`.

## 3. Input/output types

### 3.1 Input types

| Type | Location | Description |
| --- | --- | --- |
| `String raw` | `LabelParser.parse()` | Complete raw OCR text, newline-separated. |
| `List<String> blocks` | `LabelParser.parse()` | OCR text split into blocks (used as fallback for sender/receiver detection). |
| `List<ScannedCode> codes` | `LabelParser.parse()` | Barcodes and QR codes scanned by ML Kit. |

### 3.2 Output types

#### `CourierLabel`

```dart
class CourierLabel extends Equatable {
  final Party sender;
  final Party receiver;
  final List<TagGroup> groups;
  final String rawText;

  Map<String, bool> get coverage;  // which of the 12 tags were detected
  Map<String, dynamic> toJson();
}
```

The `coverage` getter returns a map of tag name → boolean, indicating whether
that tag group was detected on the label:

```dart
{
  'Sender': true,
  'Receiver': true,
  'Tracking': true,
  'Parcel': false,
  'Delivery': true,
  'Pickup': false,
  'COD': false,
  'Return': false,
  'Express': true,
  'Fragile': false,
  'QR': true,
  'Barcode': false,
}
```

#### `Party`

```dart
class Party extends Equatable {
  final String? name;
  final List<String> phones;
  final String? email;
  final String address;
  final String? postalCode;
  final String? gstin;

  bool get isEmpty;  // true when name, phones, email, and address are all empty
  Map<String, dynamic> toJson();
}
```

#### `TagGroup`

```dart
class TagGroup extends Equatable {
  final String title;  // e.g. 'Tracking', 'Parcel', 'COD'
  final Map<String, List<String>> fields;  // field name → list of values

  bool get found;  // true when fields is non-empty
}
```

Each tag group contains a map of field names to lists of extracted values.
For example, a `Tracking` tag group might contain:

```dart
{
  'Tracking Number (AWB)': ['ABC1234567'],
  'Shipment ID': ['SHIP-001'],
  'Carrier': ['Delhivery'],
}
```

#### `ScannedCode`

```dart
class ScannedCode extends Equatable {
  final String format;  // e.g. 'qrCode', 'code128', 'ean13'
  final String value;  // decoded string

  bool get isQr;  // true when format contains 'qr' (case-insensitive)
}
```

#### Tag order

The 12 tag names (in display order) are defined as a constant:

```dart
const kTagOrder = <String>[
  'Sender',
  'Receiver',
  'Tracking',
  'Parcel',
  'Delivery',
  'Pickup',
  'COD',
  'Return',
  'Express',
  'Fragile',
  'QR',
  'Barcode',
];
```

An additional `Other` group is appended for dates, GSTIN, PAN, email, phone,
and routing codes.

## 4. Endpoints used by the app

There are no network endpoints. The app uses a single local method:

### `LabelParser.parse()`

```dart
static CourierLabel parse(
  String raw,
  List<String> blocks,
  List<ScannedCode> codes,
)
```

| Aspect | Detail |
| --- | --- |
| **Parameters** | `raw` — full OCR text; `blocks` — OCR blocks (fallback); `codes` — scanned barcodes/QR codes |
| **Return type** | `CourierLabel` — contains `sender` (Party), `receiver` (Party), `groups` (List<TagGroup>), `rawText` (String) |
| **Called from** | `ScanBloc._onRequested` in `lib/bloc/scan_bloc.dart` |
| **Dart models mapped to** | `Party` (sender/receiver), `TagGroup` (12 tag groups), `ScannedCode` (input), `CourierLabel` (output) |

### Example call

```dart
final label = LabelParser.parse(
  'Sender: ABC Corp\n9876543210\n...',
  ['9876543210', '456789'],
  [ScannedCode('qrCode', '{"awb":"ABC123"}')],
);
```

Verified output shape (from executing the parser on the sample text in
`test/widget_test.dart`; `toJson()` omits `rawText` and any group that was
not found):

```json
{
  "sender": {"name": "Ramesh Kumar", "phones": ["9876543210"], "email": null, "address": "", "postalCode": null, "gstin": null},
  "receiver": {"name": "Sita Devi", "phones": [], "email": null, "address": "Kathmandu, Nepal", "postalCode": null, "gstin": null},
  "tracking": {"Tracking Number (AWB)": ["1234567890123"]},
  "delivery": {"Delivery Address": ["Kathmandu, Nepal"]},
  "cod": {"COD Amount": ["500"], "Payment Mode": ["COD"]},
  "fragile": {"Handling": ["Fragile", "Handle with care"]},
  "other": {"Phone": ["9876543210"]}
}
```

## 5. Validation rules

The parser uses the following regex patterns for field extraction. These are
**extraction patterns**, not strict validators — they identify candidate
values in unstructured text.

| Field | Pattern | Description |
| --- | --- | --- |
| **Phone** | `(?:\+?977[\s-]?)?9[78]\d{8}` | Nepal: optional `+977`, then a 10-digit number starting 97/98 |
| | `(?:\+?91[\s-]?)?[6-9]\d{9}` | India: optional `+91`, then a 10-digit number starting 6-9 |
| | `\+\d{1,3}[\s-]?\d[\d\s-]{7,12}\d` | Generic international |
| **Email** | `[\w.+-]+@[\w-]+\.[\w.-]+` | Standard email pattern |
| **Postal code** | `(?<!\d)\d{5,6}(?!\d)` | 5 or 6 digits, not part of a longer number |
| **GSTIN** | `\b\d{2}[A-Z]{5}\d{4}[A-Z]\dZ[A-Z\d]\b` | 15-character Indian GSTIN |
| **PAN** | `\b[A-Z]{5}\d{4}[A-Z]\b` | 10-character Indian PAN card |
| **Tracking number / ID** | `((?=[A-Z0-9\-]*\d)[A-Z0-9][A-Z0-9\-]{5,24})` | 6-25 chars of `[A-Z0-9-]`, at least one digit (so plain words never match) |
| **Weight** | `(\d+(?:\.\d+)?)\s*(kgs?|kilograms?|gms?|grams?|g|lbs?)\b` | Number + weight unit |
| **Dimensions** | `(\d+(?:\.\d+)?)\s*[x×*]\s*(\d+(?:\.\d+)?)\s*[x×*]\s*(\d+(?:\.\d+)?)\s*(cm\|mm\|in\|inch)?` | L x W x H with optional unit |
| **COD amount** | `(?:Rs\.?\|NPR\|INR\|₹\|\$)?\s*[\d,]+(?:\.\d+)?` | Currency symbol + number |
| **Date** | `\d{1,2}[/\-.]\d{1,2}[/\-.]\d{2,4}` or `\d{4}-\d{2}-\d{2}` or `12 Jan 2025` | DD/MM/YYYY, YYYY-MM-DD, or month name |
| **Routing code** | `[A-Z0-9\-/]{2,15}` | 2-15 alphanumeric/slash/dash |

### 5.1 Sender/Receiver header keywords

| Role | Keywords |
| --- | --- |
| **Sender** | `sender`, `shipper`, `consignor`, `ship from`, `return address`, `sold by`, `from`, `RTO` |
| **Receiver** | `receiver`, `recipient`, `consignee`, `ship to`, `deliver to`, `delivery address`, `bill to`, `dispatch to`, `to` |

### 5.2 Carrier detection

Carrier names are detected by **case-insensitive substring matching** against a
hardcoded map of 24 lookup keys mapping to 23 display names (`bluedart` and
`blue dart` both map to "Blue Dart"; `nepal can move` / `ncm` are separate
alias keys):

```
DHL, FedEx, UPS, Aramex, TNT, Delhivery, Blue Dart, DTDC, Ecom Express,
XpressBees, Shadowfax, Ekart, India Post, Speed Post, Nepal Can Move (NCM),
Pathao, Daraz, Royal Express, SF Express, China Post, USPS, Royal Mail
```

## 6. Error handling

Since there is no network layer, error handling is limited to:

- **Empty results** — if OCR produces no text and no codes, the bloc emits
  `ScanFailure` with the message: `"No text found. Try a sharper, well-lit,
  flat photo of the label."`
- **Exceptions** — if ML Kit or parsing throws, the bloc emits
  `ScanFailure('Scan failed: $e')`.
- **Parser behavior on missing data** — the parser never throws. If no values
  match any pattern, it returns a `CourierLabel` with empty sender/receiver
  and all tag groups having empty `fields` maps. The `isEmpty` and `found`
  getters allow the UI to detect this.

There is no retry logic, no rate limiting, and no validation feedback beyond
the UI.

## 7. Security

- No secrets, API keys, tokens, or credentials are used.
- No label data leaves the device; the only network traffic is the
  `google_fonts` font download, which carries no user data.
- No authentication or authorization is implemented.
- The parser operates entirely on local data (OCR text + scanned codes).

## 8. Backend contracts and assumptions that are not confirmed

### 8.1 Carrier detection

Carrier names are detected by **case-insensitive substring matching** against a
hardcoded list. This means:

- Partial matches can produce false positives (e.g. a word containing "fedex"
  as a substring).
- New carriers must be added manually to the `_carriers` map in
  `label_parser.dart`.
- No carrier-specific parsing rules exist; detection is purely keyword-based.

### 8.2 OCR quality dependency

Parsing accuracy is entirely dependent on OCR quality. The parser makes no
attempts to correct OCR errors, handle low-confidence text, or use image
preprocessing. Blurry, angled, or poorly lit images will produce degraded
results.

### 8.3 Script support

The OCR recognizer is configured with the **Latin script only** (see
`lib/services/ocr_service.dart`). Devanagari and other scripts are not
supported, despite a comment in the code suggesting Devanagari was planned.

### 8.4 Heuristic parsing

All parsing is regex-based and heuristic. There are no machine learning models
for field classification, no NLP, and no structured format detection beyond
the three QR payload formats (JSON, URL, key:value).

### 8.5 Not implemented

The following are **not implemented** and are documented as planned:

- **Remote API integration** — no HTTP client, no REST/GraphQL/gRPC endpoints.
- **Authentication** — no login, no tokens, no user accounts.
- **Local persistence** — no scan history, no SharedPreferences/Hive/Drift.
- **Localization** — no `intl`/`AppLocalizations`, no RTL support.
- **Devanagari OCR** — script configuration not updated from Latin-only.
- **Error reporting** — no Crashlytics, Sentry, or analytics.
- **Code generation** — no `build_runner`, `json_serializable`, or `freezed`.
- **Build flavors** — no debug/release signing separation, no product flavors.

## 9. Data flow diagram

```mermaid
flowchart TD
  A[User picks image] --> B[ImagePicker]
  B --> C[OcrService.scan]
  C --> D[Raw text + ScannedCode[]]
  D --> E[LabelParser.parse]
  E --> F[CourierLabel]
  F --> G[ScanSuccess state]
  G --> H[UI: tabbed result view]
  H --> I[User copies values]
```

## 10. Related documentation

- [ARCHITECTURE.md](ARCHITECTURE.md) — full architecture and data flow.
- [PRD.md](PRD.md) — product requirements and user stories.
- [DESIGN.md](DESIGN.md) — UI/UX design tokens and theming.
- [AGENTS.md](../AGENTS.md) — project rules for AI coding agents.
- [AUTH.md](AUTH.md) — authentication (not implemented).
- [DATABASE.md](DATABASE.md) — local persistence (not implemented).
- [INTEGRATIONS.md](INTEGRATIONS.md) — third-party integrations (ML Kit, google_fonts).
