# Changelog

All notable changes to Luma are documented in this file.
Versioning follows [Semantic Versioning](https://semver.org/): bump `MINOR` for new features, `PATCH` for fixes/tweaks, and increment the `+build` number in `pubspec.yaml` on every release.

## [1.1.0] - 2026-12-08

### Added
- In-app Changelog viewer accessible from Settings and About.
- `CHANGELOG.md` single source of truth synced with app version and verified by tests.

## [1.0.0] - 2026-12-08

### Added
- Hub screen with multi-device management, quick presets bar, and BLE connection status pill.
- Controller screen with color wheel, brightness/speed sliders, and built-in DMX lighting modes.
- Mock BLE mode toggle in Settings for testing without physical hardware.
- About sheet accessible from Settings.
- Luma branding, custom Android launcher icon, and iOS CocoaPods setup.
- GitHub Actions workflow to build split release APKs on push to `main`.

### Fixed
- Default to real Bluetooth instead of Mock BLE on fresh installs.
- Wait until the BLE write characteristic is ready before signaling connected.
