# CLAUDE.md — LED DMX Personal Controller

## Project Overview
A lightweight, personal-use Flutter mobile app replacing the legacy `LED LAMP` (`com.ledlamp`) Bluetooth RGB controller for `LED DMX` devices. Designed for fast daily control in dark environments with zero bloatware.

## Strict Constraints (DO NOT VIOLATE)
- **NO Music / Mic Sync feature.** Never add a Music tab, audio visualizer, or microphone/audio permissions (`RECORD_AUDIO`, `NSMicrophoneUsageDescription`).
- **NO Bloatware tabs.** Do not add Forum, Video, Account/Mine, or social feeds.
- **Bluetooth-only permissions** (plus location on Android < 12 if required by `flutter_blue_plus`).
- **Offline-first.** All core controls must work instantly without network or login.
- **BLE Throttling:** Always throttle continuous UI inputs (color wheel, brightness, speed sliders) to **40–60ms** intervals and send via `withoutResponse: true` when supported to prevent BLE buffer lockups.

## Tech Stack
- **Framework:** Flutter (stable, Dart 3+)
- **State Management:** `flutter_riverpod` (with `riverpod_annotation` / `Notifier` pattern)
- **Navigation:** `go_router`
- **Bluetooth:** `flutter_blue_plus`
- **Local Persistence:** `hive_flutter` or `shared_preferences` (JSON serialization)
- **Typography:** `Plus Jakarta Sans` (fallback `SF Pro Display`), use `FontFeature.tabularFigures()` for percentage readouts.

## Design System (OLED Dark-First)
- **Background Base:** `#050507`
- **Surface / Card:** `#121216` (85% opacity where glassmorphic)
- **Surface Elevated:** `#1C1C22` (bottom sheets, modals, inactive chips)
- **Subtle Border (OFF state):** `rgba(255, 255, 255, 0.08)`
- **Dynamic Accent:** Active device RGB color (used for card glow borders, active segmented pills, slider tracks, and radial ambient header glow)
- **Text Primary:** `#F5F5F7`
- **Text Secondary:** `#8E8E93`
- **Status Colors:** Connected `#34C759`, Scanning `#FF9F0A`, Offline `#FF453A`
- **Radii:** `24px` (Device Cards), `16px` (Effect Tiles), `999px` (Pills/Chips)

## Architecture Rules
1. Decouple BLE transport (`BleManager`) from hardware byte encoding (`LedProtocolAdapter`) so hex commands can be swapped cleanly once sniffed from the physical device.
2. Always maintain a **Mock BLE Mode** (`kUseMockBle` toggle in debug/settings) so the full UI can be tested on emulators or without physical LEDs powered on.
3. Isolate device state by `deviceId` so multiple `LED DMX` controllers operate independently and support future Group Control.

## Versioning & Changelog (REQUIRED ON EVERY CHANGE)
- **Every new feature, bug fix, or notable change MUST update both `pubspec.yaml` and `CHANGELOG.md`:**
  1. Bump `version: X.Y.Z+B` in `pubspec.yaml` (Semantic Versioning: `MAJOR` for breaking changes, `MINOR` for new features, `PATCH` for fixes/tweaks; always increment `+B`).
  2. Add a matching top section `## [X.Y.Z] - YYYY-MM-DD` to `CHANGELOG.md` using `### Added`, `### Changed`, `### Fixed`, or `### Removed` headings and `- ` bullet items.
- `CHANGELOG.md` is bundled as an app asset and powers the in-app Changelog sheet and displayed app version — never hardcode version strings in UI widgets.
- `test/changelog_test.dart` enforces that `pubspec.yaml` and the latest `CHANGELOG.md` entry stay in sync.
