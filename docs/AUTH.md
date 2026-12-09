# AUTH - Authentication and Session Security

> Status: **not implemented**. This document describes the current state
> (no authentication at all) and the constraints any future implementation
> must respect. Anything marked **planned** does not exist in code.

## 1. Authentication architecture and providers

- There is no authentication provider. No Firebase Auth, Supabase Auth,
  OAuth/OIDC client, social login button, or custom login form exists.
- Evidence: `pubspec.yaml` declares only `flutter_bloc`, `equatable`,
  `image_picker`, `google_mlkit_text_recognition`,
  `google_mlkit_barcode_scanning`, `google_fonts`, and `cupertino_icons`
  (plus `flutter_lints` in dev dependencies). There is no `firebase_auth`,
  `google_sign_in`, `sign_in_with_apple`, or similar package.
- There is no `google-services.json` (Android) and no `GoogleService-Info.plist`
  (iOS) anywhere in the repository. No Firebase configuration is present.
- The app starts directly on the scan screen: `MaterialApp.home` is
  `const ScanPage()` in `lib/main.dart`, wrapped only in a
  `BlocProvider<ScanBloc>`.

## 2. Flows

| Flow | Status |
| --- | --- |
| Registration | Not implemented |
| Login (email/password) | Not implemented |
| Logout | Not implemented |
| Social login (Google/Apple/Facebook) | Not implemented |
| Biometric unlock | Not implemented |
| Password reset / change | Not implemented |
| Anonymous / guest use | **Current behavior** - the app is usable immediately after launch, with no account |

### 2.1 Current startup flow

```mermaid
flowchart TD
    A["App launch"] --> B["main: runApp CourierOcrApp"]
    B --> C["BlocProvider creates ScanBloc"]
    C --> D["MaterialApp home = ScanPage"]
    D --> E["User can immediately tap Camera or Gallery"]
```

There is no identity check between launch and the scan screen.

## 3. Token and session management

- No tokens exist: no access token, refresh token, ID token, cookie, or
  session identifier is issued, stored, sent, or refreshed by the app.
- No HTTP client is used by app code (`http` appears in `pubspec.lock` only as
  a transitive dependency and is never imported under `lib/`).
- No `Authorization` header, interceptor, or 401-handling logic exists.

## 4. Secure storage practices

- No secure storage is used: no `flutter_secure_storage`, no direct
  Keychain/Keystore code, no `SharedPreferences`, Hive, Isar, Drift, or
  SQLite is used anywhere in `lib/`.
- Scan results live only in memory in the `ScanBloc` state
  (`ScanSuccess` carries the `CourierLabel`). Closing the app discards them.
- The picked image is referenced by path inside `ScanState`
  (`ScanLoading.imagePath` / `ScanSuccess.imagePath`) and displayed with
  `Image.file`. The app does not copy, encrypt, or delete that file.

## 5. Role-based access control and permissions

- No user roles exist. There is no concept of admin, operator, or viewer.
- The only permissions are OS-level device permissions mediated by the
  `image_picker` plugin (camera and photo library). See
  [FEATURES.md](FEATURES.md) section 4 and the permission gap noted there:
  `ios/Runner/Info.plist` currently lacks `NSCameraUsageDescription` and
  `NSPhotoLibraryUsageDescription`.

## 6. Route guards and protected screens

- None. The app has a single route (`home: const ScanPage()`), no named
  routes, no `onGenerateRoute`, no guards, and no redirect logic.
- `ScanBloc` does not check any session before processing a scan.

## 7. Mobile security practices

Current state:

| Practice | Status |
| --- | --- |
| Obfuscation (`--obfuscate --split-debug-info`) | Not configured / not used in any documented build command |
| SSL pinning | Not applicable - no network calls in app code |
| Certificate handling | Not applicable |
| Root / jailbreak detection | Not implemented |
| Secret handling | No secrets exist in the repo; `android/local.properties` holds machine-local SDK paths (`sdk.dir`, `flutter.sdk`) and must not be treated as shareable config |
| Data leaving device | OCR and barcode scanning run on-device via Google ML Kit; parsed values are only exposed through the UI and the clipboard (`copyToClipboard`, "Copy as JSON") |
| Clipboard exposure | **Known consideration**: a full label JSON (names, phones, emails, addresses, GSTIN, PAN, tracking numbers) can be copied to the system clipboard in one tap. Treat copied label data as sensitive |

Privacy note: label contents are personal data. Because ML Kit processing is
on-device and nothing is uploaded, the current design keeps that data local -
but the clipboard action and the picked-image file are the two places where
that data can persist outside the app's in-memory state.

## 8. Sequence diagram - current (no auth) scan flow

For completeness, the only security-relevant flow today is the scan flow.
There is no authentication sequence to diagram.

```mermaid
sequenceDiagram
    participant U as User
    participant P as ScanPage UI
    participant B as ScanBloc
    participant I as ImagePicker
    participant O as OcrService - ML Kit
    participant L as LabelParser

    U->>P: Tap Camera or Gallery
    P->>B: ScanRequested ImageSource
    B->>I: pickImage
    I-->>B: XFile or null - cancelled
    alt user cancelled
        B-->>P: state unchanged
    else image chosen
        B-->>P: ScanLoading imagePath
        B->>O: scan imagePath
        O-->>B: OcrResult text, blocks, codes
        B->>L: parse text, blocks, codes
        L-->>B: CourierLabel
        B-->>P: ScanSuccess imagePath, label
    end
```

## 9. If authentication is added later (planned, not implemented)

Requirements for any future auth work, recorded so it is not reinvented
inconsistently:

1. Add the auth dependency explicitly to `pubspec.yaml` and regenerate
   `pubspec.lock`; configure it per platform (placeholders only in docs -
   never commit real API keys, `google-services.json` contents, or keystore
   passwords).
2. Store tokens only in secure storage (Keychain on iOS, Keystore-backed
   storage on Android); never in `SharedPreferences` or plain files.
3. Put a route guard in front of `ScanPage` (single-route app today, so the
   guard would initially be a gate in `main.dart` / the root widget, before
   constructing the `BlocProvider` tree).
4. Add token refresh, expiry handling, and logout that clears both the token
   and the in-memory `ScanBloc` state (`ScanReset` already exists in
   `lib/bloc/scan_event.dart` but has no UI trigger - wire it or replace it
   deliberately).
5. Update this file, [API.md](API.md), and [INTEGRATIONS.md](INTEGRATIONS.md)
   in the same change.

## 10. Related documents

- [ARCHITECTURE.md](ARCHITECTURE.md) - where `ScanBloc`, DI, and navigation live today
- [API.md](API.md) - confirms there is no remote API or token handling
- [DATABASE.md](DATABASE.md) - confirms no local/secure storage is used
- [FEATURES.md](FEATURES.md) - device permissions
