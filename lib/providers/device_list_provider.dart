import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show Color, debugPrint;

import '../core/ble/ble_service.dart';
import '../core/ble/mock_ble_service.dart';
import '../core/storage/local_storage.dart';
import '../models/led_device.dart';
import '../models/rgb_pin_order.dart';
import 'ble_providers.dart';

/// Saved devices + their live connection state. All state is keyed by
/// `deviceId` (CLAUDE.md rule #3). BLE writes live in `LedController`.
class DeviceListNotifier extends Notifier<List<LedDevice>> {
  late BleService _ble;
  late LocalStorage _storage;
  Timer? _persistTimer;
  List<LedDevice>? _pendingSave;

  static const _seed = [
    LedDevice(
      id: MockBleService.deskStripId,
      advertisedName: 'LED DMX',
      customName: 'Desk Strip',
      color: Color(0xFFFF2BD6),
      brightness: 85,
    ),
    LedDevice(
      id: MockBleService.ambientCarId,
      advertisedName: 'LED DMX',
      customName: 'Ambient Car',
      color: Color(0xFF00C7BE),
      brightness: 60,
      activeModeId: 0x84,
      activeTab: ControllerTab.modes,
      pinOrder: RgbPinOrder.grb,
    ),
  ];

  @override
  List<LedDevice> build() {
    _ble = ref.watch(bleServiceProvider);
    final storage = _storage = ref.watch(localStorageProvider);

    final sub = _ble.connectedIds.listen(_applyConnected);
    ref.onDispose(() {
      sub.cancel();
      _flushPersist();
    });

    final saved = storage.loadDevices(mock: _ble.isMock) ?? (_ble.isMock ? _seed : const <LedDevice>[]);
    final connected = _ble.connectedIdsNow;

    // Auto-reconnect saved devices on launch / after a mode switch.
    Future.microtask(connectAll);

    return [for (final d in saved) d.copyWith(isConnected: connected.contains(d.id))];
  }

  void _applyConnected(Set<String> ids) {
    if (!ref.mounted) return;
    state = [
      for (final d in state)
        if (ids.contains(d.id))
          (d.isConnected && !d.isConnecting) ? d : d.copyWith(isConnected: true, isConnecting: false)
        else
          d.isConnected ? d.copyWith(isConnected: false) : d,
    ];
  }

  LedDevice? byId(String id) {
    for (final d in state) {
      if (d.id == id) return d;
    }
    return null;
  }

  /// Replace one device's state. Persisted with a short debounce so slider
  /// drags don't hammer storage.
  void update(String id, LedDevice Function(LedDevice d) fn) {
    state = [for (final d in state) d.id == id ? fn(d) : d];
    _schedulePersist();
  }

  void _schedulePersist() {
    _pendingSave = state;
    _persistTimer?.cancel();
    _persistTimer = Timer(const Duration(milliseconds: 400), _flushPersist);
  }

  /// Safe to call from onDispose: uses captured fields, never `ref`.
  void _flushPersist() {
    _persistTimer?.cancel();
    _persistTimer = null;
    final pending = _pendingSave;
    if (pending == null) return;
    _pendingSave = null;
    _storage.saveDevices(pending, mock: _ble.isMock);
  }

  Future<void> add(DiscoveredDevice found) async {
    if (byId(found.id) == null) {
      final n = state.where((d) => d.advertisedName == found.name).length;
      state = [
        ...state,
        LedDevice(id: found.id, advertisedName: found.name, customName: n == 0 ? found.name : '${found.name} ${n + 1}'),
      ];
      _schedulePersist();
    }
    await connect(found.id);
  }

  Future<void> remove(String id) async {
    state = [
      for (final d in state)
        if (d.id != id) d,
    ];
    _schedulePersist();
    try {
      await _ble.disconnect(id);
    } catch (e) {
      debugPrint('disconnect $id failed: $e');
    }
  }

  void rename(String id, String name) => update(id, (d) => d.copyWith(customName: name.trim()));

  void setPinOrder(String id, RgbPinOrder order) => update(id, (d) => d.copyWith(pinOrder: order));

  /// Returns true on success; failures leave the device marked offline.
  Future<bool> connect(String id) async {
    final ble = _ble;
    if (ble.connectedIdsNow.contains(id)) return true;
    if (byId(id)?.isConnecting ?? false) return false;
    state = [for (final d in state) d.id == id ? d.copyWith(isConnecting: true) : d];
    try {
      await ble.connect(id);
      return true;
    } catch (e) {
      debugPrint('connect $id failed: $e');
      return false;
    } finally {
      if (ref.mounted && identical(ble, _ble)) {
        final live = ble.connectedIdsNow.contains(id);
        state = [for (final d in state) d.id == id ? d.copyWith(isConnecting: false, isConnected: live) : d];
      }
    }
  }

  Future<void> connectAll() async {
    if (!ref.mounted) return;
    await Future.wait([
      for (final d in state)
        if (!d.isConnected) connect(d.id),
    ]);
  }
}

final deviceListProvider = NotifierProvider<DeviceListNotifier, List<LedDevice>>(DeviceListNotifier.new);

/// Single-device view, rebuilt only when that device changes.
final deviceProvider = Provider.family<LedDevice?, String>((ref, id) {
  return ref.watch(
    deviceListProvider.select((list) {
      for (final d in list) {
        if (d.id == id) return d;
      }
      return null;
    }),
  );
});

enum HubBleStatus { connected, scanning, offline }

/// Drives the centred status pill on the Hub.
final hubBleStatusProvider = Provider<HubBleStatus>((ref) {
  final adapter = ref.watch(adapterStatusProvider).value;
  if (adapter != null && adapter != BleAdapterStatus.on && adapter != BleAdapterStatus.unknown) {
    return HubBleStatus.offline;
  }
  final devices = ref.watch(deviceListProvider);
  final scanning = ref.watch(isScanningProvider).value ?? false;
  if (scanning || devices.any((d) => d.isConnecting)) return HubBleStatus.scanning;
  if (devices.any((d) => d.isConnected)) return HubBleStatus.connected;
  return HubBleStatus.offline;
});
