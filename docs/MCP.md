# MCP - Model Context Protocol and AI Tooling

> Status: **no MCP integration is implemented in this project.** This document
> records the verified absence, and lists what would be *proposed* only.
> Nothing below under "Proposed" exists in the repository today.

## 1. MCP overview

The Model Context Protocol (MCP) is an open protocol by which an AI client
connects to MCP *servers* that expose *tools* and *resources* (for example:
run a command, read diagnostics, query a service). A project "has MCP" only
when a server binary/script and a client configuration are present in (or
documented for) that project. Neither exists here — see §2 for the evidence.

## 2. What was checked

The repository was searched for MCP-related configuration and tooling:

- File-name search for `mcp.json`, `.mcp.json`, `.cursor/`, MCP server
  config files under the project root: **none found**.
- Content search for `mcp`, `Model Context Protocol`, Fastlane, and Codemagic
  references: hits are the project's own documentation stating that no such
  integration exists — no server code, client config, or dependency.
- No `.github/` directory, no Fastlane directory, no `codemagic.yaml`, no
  GitLab CI file, no Jenkinsfile, and no `.env*` files were found.
- `pubspec.yaml` contains no MCP-related dependency, and no Dart/Flutter MCP
  server process is launched by any script in the repo (there are no custom
  build/run scripts at all - only the standard `flutter` CLI).

## 3. Existing AI-agent support (not MCP)

The project's agent support today is file-based instructions, not a protocol
server:

| Mechanism | Location | Purpose |
| --- | --- | --- |
| Agent instructions | `AGENTS.md` (repo root) | Coding standards, architecture rules, naming conventions, and the required pre-finish commands (`flutter pub get`, `flutter analyze`, `flutter test`) for AI coding agents |
| Analyzer rules | `analysis_options.yaml` | Includes `package:flutter_lints/flutter.yaml`; no custom rules are enabled |

An AI coding agent working in this repo is expected to read `AGENTS.md` and
the relevant files in `docs/` directly.

## 4. Available tools and resources (current)

There are no MCP tools or resources exposed by this project. The tools an
agent actually has are the standard filesystem/shell/Flutter CLI commands:

```bash
flutter pub get
flutter analyze
flutter test
flutter run
flutter build apk        # documented, signing currently falls back to debug
flutter build appbundle
flutter build ios --release   # macOS only
flutter build web
flutter doctor -v
```

## 5. Proposed (not implemented)

The following are **proposals only**. Do not assume they exist.

| Proposal | What it would add | Notes |
| --- | --- | --- |
| Dart/Flutter MCP server | Expose analyzer diagnostics, device list, and hot-reload controls to an MCP client | Would need a version-pinned server binary and a client config committed to the repo (currently absent) |
| Firebase MCP server | Schema/data inspection for a Firebase backend | **Not applicable today** - the app has no Firebase project, no `google-services.json`, no `GoogleService-Info.plist` |
| Figma MCP server | Design-token / screen inspection | No Figma file is referenced anywhere in the repo; the design system lives in `lib/theme/app_theme.dart` |
| GitHub MCP server | Issues/PR automation | The directory is not currently a Git repository, so there is no remote to connect to |

## 6. Environment variables and security considerations

- No MCP-related environment variables are defined or required.
- No secrets of any kind are stored in this repository (no API keys, no
  keystore passwords, no `.env` files). `android/local.properties` contains
  only machine-local SDK paths.
- If an MCP server is introduced later: pin its version, keep its config free
  of credentials (pass secrets via the environment, never commit them), and
  document the server, its tools, and its required variables in this file in
  the same change.

## 7. Setup instructions for AI agent integration

Current, actual setup: point the agent at the repo root, have it read
`AGENTS.md` first, and run the commands listed in section 4. There is nothing
to install beyond the Flutter SDK described in [SETUP.md](SETUP.md).

## 8. Related documents

- [SETUP.md](SETUP.md) - SDK and IDE setup
- [INTEGRATIONS.md](INTEGRATIONS.md) - the integrations that do exist (ML Kit, image_picker, google_fonts)
- [../AGENTS.md](../AGENTS.md) - the agent instructions that replace MCP today
