import 'package:material_ui/material_ui.dart';

/// A hardware effect program. [id] is the byte sent in the "Set Effect Mode"
/// frame. Pin/hide flags are reserved for Phase 2.
@immutable
class LightMode {
  const LightMode({
    required this.id,
    required this.name,
    required this.icon,
    required this.preview,
    this.isPinned = false,
    this.isHidden = false,
  });

  final int id;
  final String name;
  final IconData icon;

  /// Colours used to paint the tile's preview gradient.
  final List<Color> preview;
  final bool isPinned;
  final bool isHidden;
}

/// Effect catalogue. IDs are PLACEHOLDERS in the typical `0x80–0x9C` range
/// (see docs/ble-protocol.md) and must be verified via HCI snoop capture.
const kLightModes = <LightMode>[
  LightMode(
    id: 0x80,
    name: 'Rainbow Flow',
    icon: Icons.waves_rounded,
    preview: [Color(0xFFFF3B30), Color(0xFFFFCC00), Color(0xFF34C759), Color(0xFF0A84FF), Color(0xFFBF5AF2)],
  ),
  LightMode(id: 0x81, name: 'Breathing', icon: Icons.air_rounded, preview: [Color(0xFF0A84FF), Color(0xFF0A1A33)]),
  LightMode(
    id: 0x82,
    name: 'Color Jump',
    icon: Icons.bolt_rounded,
    preview: [Color(0xFFFF2D55), Color(0xFF30D158), Color(0xFF64D2FF)],
  ),
  LightMode(
    id: 0x83,
    name: 'Warm Pulse',
    icon: Icons.local_fire_department_rounded,
    preview: [Color(0xFFFF9F0A), Color(0xFFFF453A)],
  ),
  LightMode(
    id: 0x84,
    name: 'Ocean Wave',
    icon: Icons.water_rounded,
    preview: [Color(0xFF00C7BE), Color(0xFF0A84FF), Color(0xFF1C1C7A)],
  ),
  LightMode(
    id: 0x85,
    name: 'Cyber Strobe',
    icon: Icons.flash_on_rounded,
    preview: [Color(0xFFFF2BD6), Color(0xFF00F0FF)],
  ),
  LightMode(
    id: 0x86,
    name: 'Aurora',
    icon: Icons.auto_awesome_rounded,
    preview: [Color(0xFF30D158), Color(0xFF00C7BE), Color(0xFFBF5AF2)],
  ),
  LightMode(id: 0x87, name: 'Candle', icon: Icons.whatshot_rounded, preview: [Color(0xFFFFB340), Color(0xFFFF6A00)]),
  LightMode(
    id: 0x88,
    name: 'Sunset Fade',
    icon: Icons.wb_twilight_rounded,
    preview: [Color(0xFFFF375F), Color(0xFFFF9F0A), Color(0xFF5E5CE6)],
  ),
  LightMode(id: 0x89, name: 'Police', icon: Icons.emergency_rounded, preview: [Color(0xFFFF3B30), Color(0xFF0A84FF)]),
];

LightMode? lightModeById(int? id) {
  if (id == null) return null;
  for (final m in kLightModes) {
    if (m.id == id) return m;
  }
  return null;
}
