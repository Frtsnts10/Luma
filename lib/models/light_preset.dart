import 'package:material_ui/material_ui.dart';

/// A one-tap scene applied to every connected device.
@immutable
class LightPreset {
  const LightPreset({
    required this.id,
    required this.name,
    this.color,
    this.brightness = 80,
    this.modeId,
    this.powerOff = false,
  });

  final String id;
  final String name;
  final Color? color;

  /// 1–100.
  final int brightness;

  /// null = static colour.
  final int? modeId;

  /// true for "All Off".
  final bool powerOff;

  LightPreset copyWith({String? name, Color? Function()? color, int? brightness, int? Function()? modeId}) =>
      LightPreset(
        id: id,
        name: name ?? this.name,
        color: color != null ? color() : this.color,
        brightness: brightness ?? this.brightness,
        modeId: modeId != null ? modeId() : this.modeId,
        powerOff: powerOff,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'color': color?.toARGB32(),
    'brightness': brightness,
    'modeId': modeId,
    'powerOff': powerOff,
  };

  factory LightPreset.fromJson(Map<String, dynamic> j) => LightPreset(
    id: j['id'] as String,
    name: j['name'] as String? ?? 'Preset',
    color: j['color'] == null ? null : Color(j['color'] as int),
    brightness: (j['brightness'] as int? ?? 80).clamp(1, 100),
    modeId: j['modeId'] as int?,
    powerOff: j['powerOff'] as bool? ?? false,
  );
}

const kDefaultPresets = <LightPreset>[
  LightPreset(id: 'warm_relax', name: 'Warm Relax', color: Color(0xFFFF8A3D), brightness: 55),
  LightPreset(id: 'cyberpunk', name: 'Cyberpunk', color: Color(0xFFFF2BD6), brightness: 85),
  LightPreset(id: 'focus', name: 'Focus', color: Color(0xFFE8F0FF), brightness: 100),
  LightPreset(id: 'night', name: 'Night', color: Color(0xFFFF2A00), brightness: 8),
  LightPreset(id: 'aurora', name: 'Aurora', brightness: 70, modeId: 0x86),
  LightPreset(id: 'all_off', name: 'All Off', powerOff: true),
];

const kDefaultFavorites = <Color>[
  Color(0xFFFF3B30),
  Color(0xFFFF9F0A),
  Color(0xFFFFD60A),
  Color(0xFF30D158),
  Color(0xFF00C7BE),
  Color(0xFF0A84FF),
  Color(0xFFBF5AF2),
  Color(0xFFFF2D92),
];
