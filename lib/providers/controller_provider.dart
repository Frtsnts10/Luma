import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show Color;

import '../core/ble/ble_service.dart';
import '../core/ble/command_throttler.dart';
import '../core/ble/led_protocol.dart';
import '../models/led_device.dart';
import '../models/light_preset.dart';
import 'ble_providers.dart';
import 'device_list_provider.dart';

/// High-level light actions: updates device state *and* sends the matching
/// BLE frames through a per-device [CommandThrottler].
class LedController {
  LedController(this._ref, this._ble, this._protocol);

  final Ref _ref;
  final BleService _ble;
  final LedProtocolAdapter _protocol;
  final Map<String, CommandThrottler> _throttlers = {};

  DeviceListNotifier get _devices => _ref.read(deviceListProvider.notifier);

  CommandThrottler _throttler(String id) =>
      _throttlers[id] ??= CommandThrottler(sink: (bytes) => _ble.write(id, bytes));

  bool _canSend(String id) => _ble.connectedIdsNow.contains(id);

  void _push(String id, String key, List<int> bytes) {
    if (_canSend(id)) _throttler(id).push(key, bytes);
  }

  Future<void> _now(String id, String key, List<int> bytes) async {
    if (_canSend(id)) await _throttler(id).sendNow(key, bytes);
  }

  List<int> _colorFrame(LedDevice d, Color c) =>
      _protocol.color((c.r * 255).round(), (c.g * 255).round(), (c.b * 255).round(), d.pinOrder);

  /// Changing colour/mode on a device that is off turns it on first.
  Future<void> _ensureOn(LedDevice d) async {
    if (d.isOn) return;
    _devices.update(d.id, (x) => x.copyWith(isOn: true));
    await _now(d.id, 'power', _protocol.powerOn());
  }

  Future<void> setPower(String id, bool on) async {
    _devices.update(id, (d) => d.copyWith(isOn: on));
    await _now(id, 'power', on ? _protocol.powerOn() : _protocol.powerOff());
  }

  /// Continuous input (wheel / CCT slider) — throttled.
  void setColor(String id, Color color) {
    final d = _devices.byId(id);
    if (d == null) return;
    if (!d.isOn) unawaited(_ensureOn(d));
    _devices.update(id, (x) => x.copyWith(color: color, activeModeId: () => null));
    _push(id, 'color', _colorFrame(d, color));
  }

  /// Continuous input — throttled.
  void setBrightness(String id, int percent) {
    final v = percent.clamp(1, 100);
    _devices.update(id, (d) => d.copyWith(brightness: v));
    _push(id, 'brightness', _protocol.brightness(v));
  }

  /// Continuous input — throttled.
  void setSpeed(String id, int percent) {
    final v = percent.clamp(1, 100);
    _devices.update(id, (d) => d.copyWith(speed: v));
    _push(id, 'speed', _protocol.speed(v));
  }

  Future<void> setMode(String id, int modeId) async {
    final d = _devices.byId(id);
    if (d == null) return;
    await _ensureOn(d);
    _devices.update(id, (x) => x.copyWith(activeModeId: () => modeId));
    await _now(id, 'mode', _protocol.mode(modeId));
    await _now(id, 'speed', _protocol.speed(d.speed));
  }

  void setTab(String id, ControllerTab tab) => _devices.update(id, (d) => d.copyWith(activeTab: tab));

  /// Applies [p] to every saved device (frames only reach connected ones).
  /// Returns how many connected devices received it.
  Future<int> applyPreset(LightPreset p) async {
    final targets = _ref.read(deviceListProvider);
    await Future.wait(
      targets.map((d) async {
        if (p.powerOff) return setPower(d.id, false);
        _devices.update(
          d.id,
          (x) =>
              x.copyWith(isOn: true, brightness: p.brightness, color: p.color ?? x.color, activeModeId: () => p.modeId),
        );
        await _now(d.id, 'power', _protocol.powerOn());
        if (p.modeId != null) {
          await _now(d.id, 'mode', _protocol.mode(p.modeId!));
        } else if (p.color != null) {
          await _now(d.id, 'color', _colorFrame(d, p.color!));
        }
        await _now(d.id, 'brightness', _protocol.brightness(p.brightness));
      }),
    );
    return targets.where((d) => _canSend(d.id)).length;
  }

  /// Flashes pure R → G → B so the user can check the pin order setting,
  /// then restores the previous state.
  Future<void> testPinOrder(String id) async {
    const steps = [Color(0xFFFF0000), Color(0xFF00FF00), Color(0xFF0000FF)];
    for (final c in steps) {
      final d = _devices.byId(id);
      if (d == null) return;
      await _now(id, 'color', _colorFrame(d, c));
      await Future<void>.delayed(const Duration(milliseconds: 700));
    }
    final d = _devices.byId(id);
    if (d == null) return;
    if (d.activeModeId != null) {
      await _now(id, 'mode', _protocol.mode(d.activeModeId!));
    } else {
      await _now(id, 'color', _colorFrame(d, d.color));
    }
  }

  void dispose() {
    for (final t in _throttlers.values) {
      t.dispose();
    }
  }
}

final ledControllerProvider = Provider<LedController>((ref) {
  final c = LedController(ref, ref.watch(bleServiceProvider), ref.watch(ledProtocolProvider));
  ref.onDispose(c.dispose);
  return c;
});
