# Implementation Plan — LED DMX Controller Redesign

## 1. App Architecture & Folder Structure

```text
lib/
├── main.dart
├── app.dart                           # MaterialApp.router + OLED ThemeData
├── core/
│   ├── theme/
│   │   ├── app_colors.dart            # OLED tokens & glow helpers
│   │   └── app_theme.dart
│   ├── ble/
│   │   ├── ble_service.dart           # Abstract interface (Real + Mock)
│   │   ├── flutter_blue_service.dart  # flutter_blue_plus implementation
│   │   ├── mock_ble_service.dart      # Simulated devices for UI dev/testing
│   │   ├── led_protocol.dart          # Hex command encoder + RGB pin remapper
│   │   └── command_throttler.dart     # 50ms throttle queue for sliders/wheel
│   └── storage/
│       └── local_storage.dart         # Persist devices, presets, favorites
├── models/
│   ├── led_device.dart                # Device state, customName, pinOrder
│   ├── light_mode.dart                # Effect ID, name, icon, isPinned/hidden
│   ├── light_preset.dart              # Quick scene preset
│   └── rgb_pin_order.dart             # RGB, GRB, BRG, RBG, GBR, BGR
├── providers/
│   ├── ble_providers.dart
│   ├── device_list_provider.dart
│   ├── controller_provider.dart
│   └── preset_provider.dart
└── features/
    ├── hub/
    │   ├── hub_screen.dart            # Screen 1: Device Hub
    │   └── widgets/
    │       ├── ble_status_pill.dart
    │       ├── quick_presets_bar.dart
    │       ├── device_card.dart       # Glow border, power toggle, inline slider
    │       ├── ble_scan_sheet.dart    # Bottom sheet BLE scanner
    │       └── device_settings_sheet.dart # Rename, RGB pin order, remove
    └── controller/
        ├── controller_screen.dart     # Screen 2: Persistent glow header + 2 tabs
        └── widgets/
            ├── ambient_header.dart
            ├── color_tab.dart         # HSV wheel, CCT white slider, brightness, favorites
            ├── modes_tab.dart         # 2-col effect grid + sticky speed/brightness
            └── color_wheel.dart       # CustomPainter smooth HSV wheel
```

---

## 2. Core Data Models

### `LedDevice`
- `id`: String (BLE remoteId / MAC / iOS UUID)
- `advertisedName`: String (e.g., `LED DMX`)
- `customName`: String (user-editable, e.g., `Desk Strip`)
- `isConnected`: bool
- `isOn`: bool
- `color`: Color (current RGB)
- `brightness`: int (1–100)
- `activeTab`: enum (`color`, `modes`)
- `activeModeId`: int?
- `speed`: int (1–100)
- `pinOrder`: `RgbPinOrder` (default: `RgbPinOrder.rgb`)

### `LightPreset`
- `id`: String
- `name`: String (e.g., `Warm Relax`, `Cyberpunk`, `Night`, `All Off`)
- `color`: Color?
- `brightness`: int
- `modeId`: int? (null = static color)
- `powerOff`: bool (true for `All Off`)

---

## 3. Phased Execution Roadmap

### Phase 1: Core & MVP (Build First)
**Goal:** Fully working OLED dark UI, Mock BLE mode, real `flutter_blue_plus` integration, and local persistence.

1. **Project Setup & Theme**
   - Configure `pubspec.yaml` (`flutter_riverpod`, `go_router`, `flutter_blue_plus`, `shared_preferences`, `google_fonts`).
   - Implement OLED Dark Theme (`#050507` base, `#121216` cards, dynamic glow box-shadow helper).
2. **BLE Layer & Mock Mode**
   - Build `BleService` interface, `MockBleService` (pre-populated with `Desk Strip` and `Ambient Car`), and `FlutterBlueService` (with auto-reconnect on app launch).
   - Build `LedProtocol` following `docs/ble-protocol.md` with `RgbPinOrder` byte remapping and `CommandThrottler` (50ms).
3. **Screen 1 — Device Hub**
   - Top bar: centered `BLE Connected / Scanning / Offline` pill (tap to reconnect all) + `+` scan button.
   - Horizontal `Quick Presets` chips (tap to apply to all active devices, long-press to edit).
   - `DeviceCard` list: custom name, `RGB` badge, glowing accent border matching active color (dimmed when OFF), instant Power Toggle, and inline Brightness Slider.
   - `BleScanSheet`: filters BLE devices by name prefix (`LED`, `DMX`, `ELK`) or known service UUIDs, with option to show all BLE devices.
   - `DeviceSettingsSheet` (triggered via long-press on card): rename device, change `RgbPinOrder`, remove device.
4. **Screen 2 — Light Controller (2 Tabs Only)**
   - Persistent header: back button, device custom name, power toggle, and radial ambient glow behind header matching active color.
   - 2-segment control: `Color` | `Modes`.
   - **Tab `Color`:**
     - Custom `HSV Color Wheel` with haptic feedback on drag.
     - `Warm-to-Cool White (CCT)` quick slider (2700K–6500K mapped to RGB).
     - `Brightness` slider (1–100%) with tabular-nums percentage.
     - 6–8 circular `Favorites` swatches (tap to apply, long-press to overwrite with current color).
   - **Tab `Modes`:**
     - 2-column grid of effect tiles (`Breathing`, `Rainbow Flow`, `Cyber Strobe`, `Warm Pulse`, `Color Jump`, `Ocean Wave`, etc.) with glowing active border.
     - Sticky bottom control panel with `Speed` (1–100%) and `Brightness` (1–100%) sliders.
5. **Local Persistence**
   - Save paired devices, custom names, pin orders, last color/brightness, presets, and favorite swatches locally.

**Phase 1 Acceptance Criteria:**
- App launches directly into Device Hub in < 1s with saved devices.
- Zero microphone/audio permissions in `AndroidManifest.xml` and `Info.plist`.
- Smooth 60fps dragging on Color Wheel and sliders with throttled BLE writes.
- Works end-to-end in Mock Mode and ready for real UUID/hex drop-in.

---

### Phase 2: Quality of Life & Automation
**Goal:** Multi-device control, decluttering modes, and timer automation.

1. **Group Control:** Create named groups of multiple `LED DMX` devices; single card/controller broadcasts commands to all group members concurrently.
2. **Pin / Hide Modes:** Edit button on `Modes` tab to hide unused factory strobe/flash modes and pin favorite effects to the top.
3. **Manual Hex / RGB Input:** Tap color preview pill on `Color` tab to enter exact `#RRGGBB` hex code.
4. **Sleep Timer (Fade-Out):** Timer button (15 / 30 / 60 min) that gradually steps brightness down over the final 2 minutes before sending Power OFF (plus optional hardware RTC schedule if supported by sniffed protocol).

---

### Phase 3: Backup, Sync & Quick Access
**Goal:** Portability across phones and zero-launch daily control.

1. **Config Backup / Sync:**
   - Export/Import `.json` for presets, favorites, custom names, and pin orders (BLE device pairing remains local per OS due to Android MAC vs iOS UUID differences).
   - Optional Google Sign-In + Firestore/Supabase sync if multi-device live sync is needed later.
2. **Home Screen Widget & Android Quick Settings Tile:**
   - One-tap `All On / All Off` and top 2 presets directly from home screen (`home_widget` package).