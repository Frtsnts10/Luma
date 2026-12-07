# Luma

Personal Flutter replacement for the `LED LAMP` (`com.ledlamp`) Bluetooth RGB controller for `LED DMX` lights. OLED-dark, offline-first, no mic, no bloat.

---

## Features

- **Hub screen** — glowing device cards, quick-preset chips, one-tap scan, BLE status pill
- **Controller screen** — HSV colour wheel, CCT slider, brightness, speed, 8 effect modes, favourite swatches
- **Mock BLE mode** — full UI on emulators or without hardware; frames printed to debug console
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

Mock BLE is **on by default**. Two simulated lights (`Desk Strip`, `Ambient Car`) appear immediately with a fake scanner. Every frame is printed to the debug console:

```
[MockBLE] → MOCK:DE:5K:00:00:01  7E 00 05 03 FF 2B D6 00 EF
```

Toggle mock ↔ real Bluetooth from **Settings** (⚙ icon on the Hub). The choice is persisted; mock and real device lists are stored separately.

## Tests

```bash
flutter test
```

Covers protocol frames, pin remapping, throttler timing, and full mock-mode UI flows (auto-connect, power, wheel-drag throttling, modes, All Off preset, scan → add).

## Going to real hardware

1. Capture UUIDs and frames from the original app — see `docs/ble-protocol.md` §3.
2. Edit `lib/core/ble/led_protocol.dart` (UUID candidates + frame builders) and effect IDs in `lib/models/light_mode.dart`.
3. Update `test/led_protocol_test.dart` to match sniffed bytes.
4. Disable Mock BLE mode in **Settings**.

## Project layout

```
lib/
  app.dart                      # router + LumaApp
  main.dart
  core/
    ble/                        # BleService interface, mock, flutter_blue_plus impl, throttler, protocol
    storage/                    # LocalStorage (shared_preferences)
    theme/                      # AppTheme, AppColors
    color_utils.dart
  features/
    hub/                        # HubScreen + widgets (cards, scan, presets, settings, about)
    controller/                 # ControllerScreen + tabs (colour wheel, modes)
    shared/                     # PillSlider, PowerToggle
  models/                       # LedDevice, LightMode, LightPreset, RgbPinOrder
  providers/                    # Riverpod providers
docs/
  ble-protocol.md               # BLE sniffing guide
```

## Constraints (see CLAUDE.md)

- No music / mic sync, no audio permissions
- No Forum / Account / social tabs
- BLE writes throttled to 40–60 ms, `withoutResponse: true`
- Offline-first — no network or login required

## License

MIT — see [LICENSE](LICENSE).
