# DESIGN — UI/UX Design Documentation

> Status: documentation of the current implementation (Material 3 custom theme).

## 1. Design philosophy

The app uses **Material 3** (`useMaterial3: true` in `lib/theme/app_theme.dart`)
with a **custom design system** layered on top of the Material defaults:

- Design tokens (`AppSpacing`, `AppRadius`) centralize spacing and radii.
- A custom `ThemeExtension` (`SuccessColors`) provides success semantics
  (`success`, `onSuccess`, `container`, `onContainer`) used via the
  `context.success` extension (for example `context.success.success` for the
  detected-tag dots).
- Typography is loaded with `google_fonts` (Roboto / Roboto Mono) through a
  custom `TextTheme`; `AppText.mono(context)` returns a Roboto Mono style for
  raw OCR text.
- Cupertino icons are available via `cupertino_icons` (declared in
  `pubspec.yaml`), but the app builds with `Material` widgets.
- The design deliberately uses only Material widgets plus a few custom
  containers/cards (see §4).

No Cupertino-only design system is used.

## 2. Theme, ColorScheme and dark mode

`lib/theme/app_theme.dart` defines:

- `static const _lightScheme = ColorScheme(...)` with `primary: Color(0xFF3F51B5)`
  (indigo), a full light `surface`/`onSurface`/`surfaceContainer*`/`outline*`
  set, `useMaterial3: true` is set in `_build`.
- `static const _darkScheme = ColorScheme(...)` with dark surface values
  (surface `0xFF121319`, onSurface `0xFFE3E1EA`).
- `SuccessColors` (light): `success: Color(0xFF1B7A3E)`,
  `container: Color(0xFFDDF6E4)`, `onContainer: Color(0xFF0B4620)`.
  Dark values are derived to keep the same roles.
- `AppTheme.light` / `AppTheme.dark` build a `ThemeData` with
  `useMaterial3: true`, `colorScheme`, `scaffoldBackgroundColor`,
  `textTheme`, `extensions: [success]`, divider/theme data for app bar,
  filled/outlined buttons, chips, progress indicators and snack bars.

In `lib/main.dart`:

```dart
return BlocProvider(
  create: (_) => ScanBloc(),
  child: MaterialApp(
    title: 'Courier Label Scanner',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: ThemeMode.system,
    home: const ScanPage(),
  ),
);
```

Light/dark switching follows the OS setting (`ThemeMode.system`).

## 3. Color palette

| Role | Light | Dark |
| --- | --- | --- |
| primary | `0xFF3F51B5` | `0xFFBAC3FF` |
| onPrimary | `0xFFFFFFFF` | `0xFF08218A` |
| primaryContainer / onPrimaryContainer | `0xFFDEE0FF` / `0xFF00105C` | `0xFF3F51B5` / `0xFFFFFFFF` |
| secondary | `0xFF565C84` | `0xFFBEC4F2` |
| onSecondary | `0xFFFFFFFF` | `0xFF272E53` |
| secondaryContainer / onSecondaryContainer | `0xFFE2E4F6` / `0xFF12183D` | `0xFF3E446B` / `0xFFDEE0FF` |
| error | `0xFFBA1A1A` | `0xFFFFB4AB` |
| onError | `0xFFFFFFFF` | `0xFF690005` |
| errorContainer / onErrorContainer | `0xFFFFDAD6` / `0xFF410002` | `0xFF93000A` / `0xFFFFDAD6` |
| surface | `0xFFF8F9FC` | `0xFF121319` |
| onSurface | `0xFF1A1B22` | `0xFFE3E1EA` |
| surfaceContainerLowest | `0xFFFFFFFF` | `0xFF0D0E14` |
| surfaceContainerLow | `0xFFF4F2FC` | `0xFF1A1B22` |
| surfaceContainer | `0xFFEFEDF6` | `0xFF1F1F26` |
| surfaceContainerHigh | `0xFFE9E7F0` | `0xFF292930` |
| surfaceContainerHighest | `0xFFE3E1EA` | `0xFF34343B` |
| onSurfaceVariant | `0xFF454652` | `0xFFC5C5D4` |
| outline / outlineVariant | `0xFF757684` / `0xFFC5C5D4` | `0xFF8F909E` / `0xFF454652` |
| inverseSurface / onInverseSurface | `0xFF2F3037` / `0xFFF2EFF9` | `0xFF2F3037` / `0xFFF2EFF9` |
| inversePrimary | `0xFFBAC3FF` | `0xFF3F51B5` |
| SuccessColors: success / onSuccess | `0xFF1B7A3E` / `0xFFFFFFFF` | `0xFF7FDC9A` / `0xFF00391A` |
| SuccessColors: container / onContainer | `0xFFDDF6E4` / `0xFF0B4620` | `0xFF0B4620` / `0xFFDDF6E4` |

`surfaceTint` is `Colors.transparent` in both schemes (no M3 tonal elevation
tint is applied).

## 4. Typography, spacing and sizing

Typography:

- A custom `TextTheme` is defined in `_textTheme`
  (`headlineMedium 28/36`, `headlineSmall 22/28`, `titleLarge 20/28`,
  `titleMedium 16/24`, `titleSmall 14/20`, `bodyLarge 16/24`,
  `bodyMedium 14/20`, `bodySmall 12/16`, `labelLarge 14/20`,
  `labelMedium 12/16`, `labelSmall 11/16`).
- It is applied via `GoogleFonts.robotoTextTheme(_textTheme)`
  `.apply(bodyColor: cs.onSurface, displayColor: cs.onSurface)`.
- `AppText.mono(context)` returns `GoogleFonts.robotoMono` (13px / line height 20)
  for the raw OCR text (`RawTextTab`) and other identifiers.

Spacing and radii tokens (`lib/theme/app_theme.dart`):

| Token | Value |
| --- | --- |
| `AppSpacing.xs` | 4 |
| `AppSpacing.sm` | 8 |
| `AppSpacing.md` | 12 |
| `AppSpacing.lg` | 16 |
| `AppSpacing.xl` | 24 |
| `AppSpacing.xxl` | 32 |
| `AppSpacing.page` | 16 |
| `AppRadius.sm` | 8 |
| `AppRadius.md` | 12 |
| `AppRadius.lg` | 16 |
| `AppRadius.full` | 9999 |

## 5. Layout structure

`lib/ui/scan_page.dart` — `ScanPage`:

```
Scaffold
└─ AppBar (title 'Courier Label Scanner'; actions: copy-JSON IconButton when state is ScanSuccess)
   └─ body: BlocConsumer<ScanBloc, ScanState>
      └─ Padding (EdgeInsets.fromLTRB(16, 16, 16, 0))
         └─ Column
            ├─ SourceButtons (Row: Camera FilledButton.icon + 12px + Gallery OutlinedButton.icon)
            ├─ SizedBox(height: 12)
            └─ Expanded(child: _body(state))
               ├─ ScanInitial → SingleChildScrollView(child: ScanHint)
               ├─ ScanLoading → ListView[LabelPreview(height: 200), SizedBox(32), Center(CircularProgressIndicator)]
               └─ ScanSuccess → _ResultView (key: ValueKey(imagePath))
```

`_ResultView` (in `lib/ui/scan_page.dart`):

```
Column
├─ LabelPreview(path, height: 160)
├─ SizedBox(height: 8)
├─ TabBar (isScrollable: true, tabAlignment: TabAlignment.start, 14 tabs from kResultTabs)
└─ Expanded(TabBarView of one SingleChildScrollView per tab)
```

Tab contents are built by `_tabContent(tab)`:

- `Summary` → `SummaryTab` (progress bar + per-tag chips that jump to tabs)
- `Sender` / `Receiver` → `PartyTab`
- `Tracking`, `Parcel`, `Delivery`, `Pickup`, `COD`, `Return`, `Express`,
  `Fragile` → `GroupTab`
- `QR`, `Barcode` → `GroupTab` (fields from the scanned codes)
- `Raw text` → `RawTextTab`

### Responsive and adaptive behavior

Verified in code: there are **no** `LayoutBuilder`, `OrientationBuilder`, or
width/`MediaQuery` breakpoint branches anywhere in `lib/`, and no
`SystemChrome` orientation lock. The layout is a single fluid column
(16px page padding, `Expanded` body, scrollable `TabBar`, `Wrap`ped chips),
so it adapts only by stretching/scrolling:

- **Phones (portrait/landscape):** the primary target. Rotating reflows the
  same column; the preview keeps its fixed height (200 loading / 160 result)
  and `BoxFit.cover` crops the photo.
- **Tablets / foldables:** no two-pane or breakpoint layout exists — content
  simply stretches to the wider surface. iOS explicitly allows all
  orientations on iPad (`UISupportedInterfaceOrientations~ipad` in
  `ios/Runner/Info.plist`); Android handles rotation natively
  (`orientation|screenSize|...` in `configChanges`).
- **Desktop/web windows:** same single-column layout in a resizable window;
  no desktop-specific navigation appears at large widths.

## 6. Reusable widgets (actual shared widgets)

All in `lib/widgets/scan_widgets.dart` (plus theme helpers in
`lib/theme/app_theme.dart`):

| Widget | Purpose |
| --- | --- |
| `SourceButtons` | Camera (FilledButton.icon) and Gallery (OutlinedButton.icon) buttons; dispatches `ScanRequested` with the matching `ImageSource`. |
| `ScanHint` | Empty state: icon + explanatory text. |
| `LabelPreview` | Rounded (`AppRadius.lg`) image preview using `Image.file` with a fixed height and `BoxFit.cover`. |
| `SummaryTab` | "Tags detected: x / 12", a `LinearProgressIndicator`, and `ActionChip`s per tag; tapping a chip animates to the matching tab. |
| `PartyTab` | Title, icon and "label: value" rows for a `Party`. |
| `GroupTab` | Title ("<tab> tag"), icon and the fields of the matching `TagGroup` (or an empty message). |
| `RawTextTab` | `SelectableText` with `AppText.mono` style. |
| `SectionCard` | Card with icon + title, divider, and content. |
| `EmptyTag` | "No {tag} info found on this label." message (tag name interpolated). |
| `FieldsView` | For each field: field label, then chips with each value; tapping a chip copies the value. |
| `KeyValueRow` | "label" (fixed 90px) + selectable value + copy `InkWell`. |
| `copyToClipboard` | Copies text and shows a SnackBar "Copied $text". |

Constants: `kResultTabs` (14 tabs) and `kTabIcons` (icon per tab).

## 7. Navigation structure and screen map

There is a single screen (`ScanPage`), no named routes and no navigation
package (no go_router / auto_route). Navigation is the default `Navigator`
with `home: const ScanPage()`.

```mermaid
flowchart TD
    App[main.dart: runApp CourierOcrApp] --> Provider[BlocProvider ScanBloc]
    Provider --> MaterialApp
    MaterialApp --> Home[ScanPage - home route]
    Home --> Buttons[SourceButtons: Camera / Gallery]
    Buttons --> Event[ScanRequested event]
    Event --> Bloc[ScanBloc _onRequested]
    Bloc --> Picker[ImagePicker.pickImage]
    Picker --> Loading[ScanLoading state]
    Loading --> Ocr[OcrService.scan]
    Ocr --> Success[ScanSuccess with CourierLabel]
    Success --> Result[_ResultView: LabelPreview + TabBar + TabBarView]
    Result --> Tabs[kResultTabs: Summary, Sender, Receiver, Tracking, Parcel, Delivery, Pickup, COD, Return, Express, Fragile, QR, Barcode, Raw text]
```

## 8. Animations and transitions

No custom animation code exists. The app relies on Material defaults:
- TabBar indicator transitions, TabBarView swipe between tabs.
- SnackBar show/hide (floating behavior configured in the snack bar theme).
- Page/theme transitions from `MaterialApp`.
- Circular progress for the loading state.
- ActionChip/ripple press feedback from Material.

## 9. Accessibility

- Semantics: Material widgets provide default semantics (buttons have labels
  via their `Text`/`Icon` tooltips; the copy button has `tooltip: 'Copy as
  JSON'`).
- Text scaling: no custom `MediaQuery` textScaler manipulation; the app
  inherits system font scale. `SelectableText` is used for the raw text and
  values so they can be selected/read.
- Contrast: light/dark `ColorScheme` pairs were hand-picked; success colors
  have container/onContainer pairs for contrast.
- Touch targets: Filled/Outline buttons use the theme minimum height of 48
  (`FilledButtonThemeData` / `OutlinedButtonThemeData` set
  `minimumSize: Size(0, 48)`); tab height is 48; icon sizes are 18 for tab
  icons.
- Known gaps: no explicit `Semantics` labels, no screen-reader-specific
  announcements for scan results, no reduced-motion handling.

## 10. Localization and RTL

- No localization framework is used (no `intl`, no `AppLocalizations`).
- All user-visible strings are hard-coded English literals in Dart files.
- No RTL handling; the default `Directionality` LTR applies.

## 11. Platform-specific UI behavior

- Android: uses Material widgets; launch theme from `android/app/src/main/res/values/styles.xml`.
- iOS: standard Flutter template (storyboards, `UIWindowScene` scene manifest
  in `ios/Runner/Info.plist`); supports portrait and landscape orientations
  (`UISupportedInterfaceOrientations`).
- Web: uses the default Flutter web runner; `web/manifest.json` sets
  `display: standalone`.
- No platform-specific Dart code branches on platform.

## 12. User experience workflows

Workflow A — capture from camera:
1. Scan screen shows hint + "Camera" / "Gallery" buttons.
2. Tap "Camera" → `ScanRequested(ImageSource.camera)`.
3. Image picker opens; cancel → nothing changes.
4. Image chosen → `ScanLoading(imagePath)`: preview + progress indicator.
5. OCR + barcode scan completes → `ScanSuccess` with parsed label (or
   `ScanFailure` SnackBar if no text/codes found).

Workflow B — capture from gallery: same, with "Gallery".

Workflow C — read result:
1. Result view shows the label preview.
2. Tabs: Summary (coverage + chips), Sender, Receiver, tag groups,
   QR, Barcode, Raw text.
3. Tap a value → copy SnackBar; AppBar copy button → copies the JSON of the
   label.

ScanReset event exists but is not currently dispatched by any UI element.
