# Luma

Personal Flutter replacement for the `LED LAMP` (`com.ledlamp`) Bluetooth RGB controller for `LED DMX` lights. OLED-dark, offline-first, no mic, no bloat.

---

## About

Luma is built for fast, distraction-free daily control of `LED DMX` Bluetooth lights in dark environments. Unlike the stock `LED LAMP` app, Luma has no account walls, no social feeds, no microphone/music sync, and no unnecessary permissions — just direct BLE control with an OLED-dark interface that stays out of the way.

## Features

- **Hub screen** — glowing device cards, quick-preset chips, one-tap scan, BLE status pill
- **Controller screen** — HSV colour wheel, CCT slider, brightness, speed, 8 effect modes, favourite swatches
- **In-app Changelog** — release history powered by [`CHANGELOG.md`](CHANGELOG.md), accessible from Settings and About
- **Mock BLE mode** — optional simulated lights for emulators or testing without hardware; frames printed to debug console
- **Persistence** — devices, names, pin order, last state, presets, and favourites survive restarts
- **Throttled writes** — 50 ms latest-wins to prevent BLE buffer lock-ups

## Stack

| Concern | Package |
|---|---|
| Framework | Flutter (stable, Dart 3+) |
| State | `flutter_riverpod` |
| Navigation | `go_router` |
| Bluetooth | `flutter_blue_plus` |
| Storage | `shared_preferences` |
| Font | Plus Jakarta Sans (bundled, offline) |

## Run

```bash
flutter pub get
flutter run              # phone / emulator
flutter run -d chrome    # quick UI check in mock mode
```

Real Bluetooth is **on by default**. To test without physical LEDs, enable **Mock BLE mode** from **Settings** (tune icon on the Hub) — two simulated lights (`Desk Strip`, `Ambient Car`) and a fake scanner will appear, and every frame is printed to the debug console:

```
[MockBLE] → MOCK:DE:5K:00:00:01  7E 00 05 03 FF 2B D6 00 EF
```

The choice is persisted; mock and real device lists are stored separately.

## Build & CI

Build split release APKs locally:

```bash
flutter build apk --split-per-abi --release
```

Pushing to `main` also triggers [`.github/workflows/build-apk.yml`](.github/workflows/build-apk.yml) to build and upload split release APKs as workflow artifacts.

## Tests

```bash
flutter test
```

Covers protocol frames, pin remapping, throttler timing, changelog parsing & `pubspec.yaml` version sync, and mock-mode UI flows.

## Going to real hardware

1. Capture UUIDs and frames from the original app — see [`docs/ble-protocol.md`](docs/ble-protocol.md) §3.
2. Edit `lib/core/ble/led_protocol.dart` (UUID candidates + frame builders) and effect IDs in `lib/models/light_mode.dart`.
3. Update `test/led_protocol_test.dart` to match sniffed bytes.
4. Ensure **Mock BLE mode** is off in **Settings**.

## Versioning & Changelog

See [`CHANGELOG.md`](CHANGELOG.md) for the full release history. Every feature or fix bumps `version` in `pubspec.yaml` (`X.Y.Z+B`) and adds a matching entry to `CHANGELOG.md`, verified by `test/changelog_test.dart`.

## Project layout

```
lib/
  app.dart                      # router + LumaApp
  main.dart
  core/
    ble/                        # BleService interface, mock, flutter_blue_plus impl, throttler, protocol
    storage/                    # LocalStorage (shared_preferences)
    theme/                      # AppTheme, AppColors
    changelog.dart              # CHANGELOG.md parser + version providers
    color_utils.dart
  features/
    hub/                        # HubScreen + widgets (cards, scan, presets, settings, about, changelog)
    controller/                 # ControllerScreen + tabs (colour wheel, modes)
    shared/                     # PillSlider, PowerToggle
  models/                       # LedDevice, LightMode, LightPreset, RgbPinOrder
  providers/                    # Riverpod providers
docs/
  ble-protocol.md               # BLE sniffing guide
.github/workflows/
  build-apk.yml                 # Release APK CI workflow
CHANGELOG.md                    # Release history (bundled as app asset)
```

## Constraints (see [CLAUDE.md](CLAUDE.md))

- No music / mic sync, no audio permissions
- No Forum / Account / social tabs
- BLE writes throttled to 40–60 ms, `withoutResponse: true`
- Offline-first — no network or login required

## License

MIT — see [LICENSE](LICENSE).
