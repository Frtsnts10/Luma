# LED DMX Controller

Personal Flutter replacement for the `LED LAMP` (`com.ledlamp`) app. OLED-dark, two screens, no bloat, no mic.
See `CLAUDE.md` (rules), `plan.md` (roadmap) and `docs/ble-protocol.md` (BLE bytes).

## Run

```bash
flutter pub get
flutter run            # phone / emulator
flutter run -d chrome  # quick UI check in mock mode
```

**Mock BLE mode is ON by default.** You get two pre-paired simulated lights (`Desk Strip`, `Ambient Car`)
and a fake scanner. Every frame that would be written is printed to the debug console:

```
[MockBLE] → MOCK:DE:5K:00:00:01  7E 00 05 03 FF 2B D6 00 EF
```

Toggle mock ↔ real Bluetooth from the **⚙ (tune) icon** on the Hub. The choice is persisted, and mock and real
device lists are stored separately. The first-launch default is `kUseMockBle` in `lib/providers/ble_providers.dart`.

## Phase 1 status

| Area | Where |
| --- | --- |
| OLED theme, glow helper, bundled Plus Jakarta Sans (offline) | `lib/core/theme/` |
| BLE transport interface, mock, flutter_blue_plus impl (auto-reconnect) | `lib/core/ble/*_service.dart` |
| Byte encoder + RGB pin-order remap (**placeholder frames**) | `lib/core/ble/led_protocol.dart` |
| 50 ms latest-wins write throttle | `lib/core/ble/command_throttler.dart` |
| Hub: status pill (tap = reconnect all), presets, glowing cards, scan sheet, device settings | `lib/features/hub/` |
| Controller: ambient glow header, Color tab (HSV wheel, CCT, brightness, favorites), Modes tab | `lib/features/controller/` |
| Persistence (devices, names, pin order, last state, presets, favorites) | `lib/core/storage/local_storage.dart` |

Gestures: **tap** a card to open its controller, **long-press** it (or the controller title) for settings, **long-press**
a preset chip to edit it, and **long-press** a favorite swatch to overwrite it with the current colour.

## Going to real hardware

1. Follow `docs/ble-protocol.md` §3 to capture UUIDs and frames from the original app.
2. Edit only `lib/core/ble/led_protocol.dart` (UUID candidates + frame builders) and the effect IDs in
   `lib/models/light_mode.dart`. Then update `test/led_protocol_test.dart` to the sniffed bytes.
3. Turn Mock BLE mode off in Settings.

## Tests

```bash
flutter test
```

Covers protocol frames and pin remapping, throttler timing, and full mock-mode UI flows (auto-connect, power,
wheel-drag throttling, modes, the All Off preset, and scan → add).
