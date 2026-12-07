import 'dart:convert';

import 'package:material_ui/material_ui.dart' show Color, debugPrint;
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/led_device.dart';
import '../../models/light_preset.dart';

/// JSON persistence on top of shared_preferences.
///
/// Devices are namespaced by BLE mode so mock devices never leak into the
/// real device list (and vice-versa).
class LocalStorage {
  LocalStorage(this._prefs);

  final SharedPreferences _prefs;

  static const _kUseMock = 'settings.useMockBle';
  static const _kPresets = 'presets.v1';
  static const _kFavorites = 'favorites.v1';
  static String _devicesKey(bool mock) => mock ? 'devices.mock.v1' : 'devices.real.v1';

  bool? get useMockBle => _prefs.getBool(_kUseMock);
  Future<void> setUseMockBle(bool v) => _prefs.setBool(_kUseMock, v);

  /// Returns null when nothing was ever saved (used to seed mock devices).
  List<LedDevice>? loadDevices({required bool mock}) =>
      _decodeList(_prefs.getString(_devicesKey(mock)), LedDevice.fromJson);

  Future<void> saveDevices(List<LedDevice> devices, {required bool mock}) =>
      _prefs.setString(_devicesKey(mock), jsonEncode([for (final d in devices) d.toJson()]));

  List<LightPreset>? loadPresets() => _decodeList(_prefs.getString(_kPresets), LightPreset.fromJson);
  Future<void> savePresets(List<LightPreset> presets) =>
      _prefs.setString(_kPresets, jsonEncode([for (final p in presets) p.toJson()]));

  List<Color>? loadFavorites() {
    final raw = _prefs.getStringList(_kFavorites);
    return raw?.map((s) => Color(int.parse(s))).toList();
  }

  Future<void> saveFavorites(List<Color> colors) =>
      _prefs.setStringList(_kFavorites, [for (final c in colors) c.toARGB32().toString()]);

  static List<T>? _decodeList<T>(String? raw, T Function(Map<String, dynamic>) fromJson) {
    if (raw == null) return null;
    try {
      return [for (final e in jsonDecode(raw) as List) fromJson(e as Map<String, dynamic>)];
    } catch (e) {
      debugPrint('LocalStorage: discarding corrupt data: $e');
      return null;
    }
  }
}
