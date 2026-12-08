import 'dart:async';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:material_ui/material_ui.dart' show debugPrint;

import 'ble_service.dart';
import 'led_protocol.dart';

/// Real BLE transport on top of flutter_blue_plus.
///
/// Auto-reconnect: devices we've been asked to connect to are "wanted"; if one
/// drops unexpectedly we retry with backoff (2s, 4s, 8s) before giving up.
class FlutterBlueService implements BleService {
  FlutterBlueService({this.protocol = const LedProtocol()}) {
    _scanSub = FlutterBluePlus.scanResults.listen(_onScanResults);
  }

  final LedProtocolAdapter protocol;

  final _scanResultsCtrl = StreamController<List<DiscoveredDevice>>.broadcast();
  final _connectedCtrl = StreamController<Set<String>>.broadcast();
  final Map<String, BluetoothCharacteristic> _writeChars = {};
  final Map<String, StreamSubscription<BluetoothConnectionState>> _connSubs = {};
  final Set<String> _wanted = {};
  final Map<String, int> _retries = {};
  Set<String> _connectedIds = {};
  StreamSubscription<List<ScanResult>>? _scanSub;

  @override
  bool get isMock => false;

  @override
  Stream<BleAdapterStatus> get adapterStatus => FlutterBluePlus.adapterState.map(
    (s) => switch (s) {
      BluetoothAdapterState.on => BleAdapterStatus.on,
      BluetoothAdapterState.off || BluetoothAdapterState.turningOff => BleAdapterStatus.off,
      BluetoothAdapterState.turningOn => BleAdapterStatus.off,
      BluetoothAdapterState.unauthorized => BleAdapterStatus.unauthorized,
      BluetoothAdapterState.unavailable => BleAdapterStatus.unavailable,
      BluetoothAdapterState.unknown => BleAdapterStatus.unknown,
    },
  );

  @override
  Stream<List<DiscoveredDevice>> get scanResults => _scanResultsCtrl.stream;

  @override
  Stream<bool> get isScanning => FlutterBluePlus.isScanning;

  @override
  Stream<Set<String>> get connectedIds => _connectedCtrl.stream;

  @override
  Set<String> get connectedIdsNow => _connectedIds;

  void _onScanResults(List<ScanResult> results) {
    final known = LedProtocol.knownServiceUuids.map(Guid.new).toSet();
    final list = <DiscoveredDevice>[];
    for (final r in results) {
      final name = r.advertisementData.advName.isNotEmpty ? r.advertisementData.advName : r.device.platformName;
      final hasKnownService = r.advertisementData.serviceUuids.any(known.contains);
      list.add(
        DiscoveredDevice(
          id: r.device.remoteId.str,
          name: name.isEmpty ? 'Unknown device' : name,
          rssi: r.rssi,
          isLikelyLed: hasKnownService || looksLikeLedName(name),
        ),
      );
    }
    list.sort((a, b) => b.rssi.compareTo(a.rssi));
    _scanResultsCtrl.add(list);
  }

  @override
  Future<void> startScan({Duration timeout = const Duration(seconds: 12)}) async {
    if (FlutterBluePlus.isScanningNow) await FlutterBluePlus.stopScan();
    await FlutterBluePlus.startScan(
      timeout: timeout,
      // Required for Web Bluetooth to expose these services after connecting.
      webOptionalServices: LedProtocol.knownServiceUuids.map(Guid.new).toList(),
    );
  }

  @override
  Future<void> stopScan() => FlutterBluePlus.stopScan();

  @override
  Future<void> connect(String deviceId) async {
    _wanted.add(deviceId);
    final device = BluetoothDevice.fromId(deviceId);

    _connSubs[deviceId] ??= device.connectionState.listen((state) {
      if (state == BluetoothConnectionState.connected) {
        // Do NOT mark connected here — connect() does it after resolving
        // the write characteristic. Marking early causes silent write drops
        // during the discoverServices() window.
      } else {
        // Only a drop from a live connection triggers auto-reconnect; the
        // initial "disconnected" emitted before connecting must not.
        final wasConnected = _connectedIds.contains(deviceId);
        _writeChars.remove(deviceId);
        _setConnected(deviceId, false);
        if (wasConnected) _maybeReconnect(deviceId);
      }
    });

    if (device.isConnected && _writeChars.containsKey(deviceId)) return;

    // Personal-use project → nonprofit licence tier of flutter_blue_plus.
    await device.connect(license: License.nonprofit, timeout: const Duration(seconds: 12), mtu: null);
    _writeChars[deviceId] = await _resolveWriteCharacteristic(device);
    _retries.remove(deviceId);
    _setConnected(deviceId, true);
  }

  Future<BluetoothCharacteristic> _resolveWriteCharacteristic(BluetoothDevice device) async {
    final services = await device.discoverServices();

    for (final cand in protocol.uuidCandidates) {
      final sGuid = Guid(cand.service);
      final cGuid = Guid(cand.characteristic);
      for (final s in services.where((s) => s.serviceUuid == sGuid)) {
        for (final c in s.characteristics) {
          if (c.characteristicUuid == cGuid) return c;
        }
      }
    }

    // Fallback: first writable characteristic outside the generic GAP/GATT services.
    for (final s in services) {
      final short = s.serviceUuid.str.toLowerCase();
      if (short == '1800' || short == '1801') continue;
      for (final c in s.characteristics) {
        if (c.properties.writeWithoutResponse || c.properties.write) {
          debugPrint('BLE: using fallback write characteristic ${c.characteristicUuid} on ${s.serviceUuid}');
          return c;
        }
      }
    }
    throw StateError('No writable characteristic found on ${device.remoteId}');
  }

  void _maybeReconnect(String deviceId) {
    if (!_wanted.contains(deviceId)) return;
    final attempt = (_retries[deviceId] ?? 0) + 1;
    if (attempt > 3) return;
    _retries[deviceId] = attempt;
    Future<void>.delayed(Duration(seconds: 1 << attempt), () async {
      if (!_wanted.contains(deviceId) || _connectedIds.contains(deviceId)) return;
      try {
        await connect(deviceId);
      } catch (e) {
        debugPrint('BLE: reconnect $deviceId attempt $attempt failed: $e');
        _maybeReconnect(deviceId);
      }
    });
  }

  void _setConnected(String id, bool connected) {
    final next = {..._connectedIds};
    connected ? next.add(id) : next.remove(id);
    if (next.length == _connectedIds.length && next.containsAll(_connectedIds)) return;
    _connectedIds = Set.unmodifiable(next);
    _connectedCtrl.add(_connectedIds);
  }

  @override
  Future<void> disconnect(String deviceId) async {
    _wanted.remove(deviceId);
    _retries.remove(deviceId);
    _writeChars.remove(deviceId);
    await BluetoothDevice.fromId(deviceId).disconnect();
    await _connSubs.remove(deviceId)?.cancel();
    _setConnected(deviceId, false);
  }

  @override
  Future<void> write(String deviceId, List<int> bytes) async {
    final c = _writeChars[deviceId];
    if (c == null) throw StateError('Device $deviceId not connected');
    await c.write(bytes, withoutResponse: c.properties.writeWithoutResponse);
  }

  @override
  Future<void> dispose() async {
    _wanted.clear();
    await _scanSub?.cancel();
    for (final s in _connSubs.values) {
      await s.cancel();
    }
    for (final id in _connectedIds) {
      await BluetoothDevice.fromId(id).disconnect();
    }
    await _scanResultsCtrl.close();
    await _connectedCtrl.close();
  }
}
