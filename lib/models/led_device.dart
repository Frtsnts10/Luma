import 'package:material_ui/material_ui.dart';

import 'rgb_pin_order.dart';

enum ControllerTab { color, modes }

@immutable
class LedDevice {
  const LedDevice({
    required this.id,
    required this.advertisedName,
    required this.customName,
    this.isConnected = false,
    this.isConnecting = false,
    this.isOn = true,
    this.color = const Color(0xFFFF8A3D),
    this.brightness = 80,
    this.activeTab = ControllerTab.color,
    this.activeModeId,
    this.speed = 50,
    this.pinOrder = RgbPinOrder.rgb,
  });

  /// BLE remoteId (Android MAC / iOS UUID / mock id).
  final String id;
  final String advertisedName;
  final String customName;

  // Runtime-only (not persisted).
  final bool isConnected;
  final bool isConnecting;

  final bool isOn;

  /// Current colour at full intensity; brightness is applied separately.
  final Color color;

  /// 1–100.
  final int brightness;
  final ControllerTab activeTab;

  /// Non-null when an effect mode is running instead of a static colour.
  final int? activeModeId;

  /// 1–100.
  final int speed;
  final RgbPinOrder pinOrder;

  String get displayName => customName.trim().isEmpty ? advertisedName : customName;

  LedDevice copyWith({
    String? customName,
    bool? isConnected,
    bool? isConnecting,
    bool? isOn,
    Color? color,
    int? brightness,
    ControllerTab? activeTab,
    int? Function()? activeModeId,
    int? speed,
    RgbPinOrder? pinOrder,
  }) {
    return LedDevice(
      id: id,
      advertisedName: advertisedName,
      customName: customName ?? this.customName,
      isConnected: isConnected ?? this.isConnected,
      isConnecting: isConnecting ?? this.isConnecting,
      isOn: isOn ?? this.isOn,
      color: color ?? this.color,
      brightness: brightness ?? this.brightness,
      activeTab: activeTab ?? this.activeTab,
      activeModeId: activeModeId != null ? activeModeId() : this.activeModeId,
      speed: speed ?? this.speed,
      pinOrder: pinOrder ?? this.pinOrder,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'advertisedName': advertisedName,
    'customName': customName,
    'isOn': isOn,
    'color': color.toARGB32(),
    'brightness': brightness,
    'activeTab': activeTab.name,
    'activeModeId': activeModeId,
    'speed': speed,
    'pinOrder': pinOrder.name,
  };

  factory LedDevice.fromJson(Map<String, dynamic> j) => LedDevice(
    id: j['id'] as String,
    advertisedName: j['advertisedName'] as String? ?? 'LED DMX',
    customName: j['customName'] as String? ?? '',
    isOn: j['isOn'] as bool? ?? true,
    color: Color(j['color'] as int? ?? 0xFFFF8A3D),
    brightness: (j['brightness'] as int? ?? 80).clamp(1, 100),
    activeTab: ControllerTab.values.firstWhere((t) => t.name == j['activeTab'], orElse: () => ControllerTab.color),
    activeModeId: j['activeModeId'] as int?,
    speed: (j['speed'] as int? ?? 50).clamp(1, 100),
    pinOrder: RgbPinOrder.fromName(j['pinOrder'] as String?),
  );

  @override
  bool operator ==(Object other) =>
      other is LedDevice &&
      other.id == id &&
      other.advertisedName == advertisedName &&
      other.customName == customName &&
      other.isConnected == isConnected &&
      other.isConnecting == isConnecting &&
      other.isOn == isOn &&
      other.color == color &&
      other.brightness == brightness &&
      other.activeTab == activeTab &&
      other.activeModeId == activeModeId &&
      other.speed == speed &&
      other.pinOrder == pinOrder;

  @override
  int get hashCode => Object.hash(
    id,
    advertisedName,
    customName,
    isConnected,
    isConnecting,
    isOn,
    color,
    brightness,
    activeTab,
    activeModeId,
    speed,
    pinOrder,
  );
}
