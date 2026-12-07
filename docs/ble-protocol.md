# BLE Protocol Reference — `LED DMX` (`com.ledlamp`)

> **Status:** Draft / Pending Hardware Verification.
> Default values below use the common 9-byte `7E ... EF` (ELK-BLEDOM / LotusLantern / LED DMX) family format. Update UUIDs and byte frames after capturing with **nRF Connect** and **Wireshark (Bluetooth HCI Snoop Log)**.

## 1. GATT UUIDs (Verify via nRF Connect)
- **Primary Service UUID:** `0000fff0-0000-1000-8000-00805f9b34fb` *(common alt: `0xFFE0`, `0xAE00`)*
- **Write Characteristic UUID:** `0000fff3-0000-1000-8000-00805f9b34fb` *(common alt: `0xFFE1`, `0xAE01`)*
- **Write Property:** Prefer `WRITE_WITHOUT_RESPONSE` for real-time color/brightness updates.

## 2. Standard 9-Byte Command Frames (Placeholder — Verify via HCI Log)

| Action | Hex Frame | Notes |
| :--- | :--- | :--- |
| **Power ON** | `7E 00 04 F0 00 01 FF 00 EF` | Alt: `7E 00 04 01 00 00 00 00 EF` |
| **Power OFF** | `7E 00 04 00 00 00 FF 00 EF` | Alt: `7E 00 04 00 00 00 00 00 EF` |
| **Set RGB Color** | `7E 00 05 03 RR GG BB 00 EF` | Apply `RgbPinOrder` remapping to `RR GG BB` |
| **Set Brightness** | `7E 00 01 LL 00 00 00 00 EF` | `LL` = `0x00` to `0x64` (0–100) |
| **Set Effect Mode** | `7E 00 03 MM 03 00 00 00 EF` | `MM` = Mode ID (`0x80`–`0x9C` typical) |
| **Set Effect Speed** | `7E 00 02 SS 00 00 00 00 EF` | `SS` = `0x00` to `0x64` (0–100) |

## 3. Hardware Verification Checklist
Before disabling `kUseMockBle`, capture the following from the original `LED LAMP` app:
1. Connect to `LED DMX` in **nRF Connect** and record exact `Service UUID` and `Write Characteristic UUID`.
2. Enable Android **Bluetooth HCI snoop log**, toggle Power ON/OFF, set pure Red (`#FF0000`), Green (`#00FF00`), Blue (`#0000FF`), Brightness 50%/100%, and 2–3 Effects.
3. Filter in Wireshark using `btatt.opcode == 0x52 || btatt.opcode == 0x12`.
4. Replace placeholder bytes in `lib/core/ble/led_protocol.dart`.