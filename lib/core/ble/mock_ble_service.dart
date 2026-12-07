import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart' show debugPrint;

import 'ble_service.dart';
import 'led_protocol.dart';

/// Simulated BLE stack so the full UI works on emulators / without hardware.
class MockBleService implements BleService {
  MockBleService({this.connectDelay = const Duration(milliseconds: 700), this.logWrites = true});

  static const deskStripId = 'MOCK:DE:5K:00:00:01';
  static const ambientCarId = 'MOCK:CA:R0:00:00:02';

  /// Devices "in range". The first two are the pre-paired seed devices.
  static const _world = <DiscoveredDevice>[
    DiscoveredDevice(id: deskStripId, name: 'LED DMX', rssi: -48, isLikelyLed: true),
    DiscoveredDevice(id: ambientCarId, name: 'LED DMX', rssi: -61, isLikelyLed: true),
    DiscoveredDevice(id: 'MOCK:BE:D0:00:00:03', name: 'LED DMX', rssi: -70, isLikelyLed: true),
    DiscoveredDevice(id: 'MOCK:EL:K0:00:00:04', name: 'ELK-BLEDOM', rssi: -77, isLikelyLed: true),
    DiscoveredDevice(id: 'MOCK:BU:DS:00:00:05', name: 'Galaxy Buds Pro', rssi: -55, isLikelyLed: false),
    DiscoveredDevice(id: 'MOCK:TV:00:00:00:06', name: '[TV] Living Room', rssi: -82, isLikelyLed: false),
    DiscoveredDevice(id: 'MOCK:BA:ND:00:00:07', name: 'Mi Smart Band', rssi: -88, isLikelyLed: false),
  ];

  final Duration connectDelay;
  final bool logWrites;

  /// Every frame written, newest last (inspectable in tests / debug).
  final List<({String deviceId, List<int> bytes})> writes = [];

  final _scanResults = StreamController<List<DiscoveredDevice>>.broadcast();
  final _isScanning = StreamController<bool>.broadcast();
  final _connected = StreamController<Set<String>>.broadcast();
  final _rand = Random();

  Set<String> _connectedIds = {};
  Timer? _scanTimer;
  Timer? _scanTimeout;
  bool _disposed = false;

  @override
  bool get isMock => true;

  @override
  Stream<BleAdapterStatus> get adapterStatus => Stream.value(BleAdapterStatus.on);

  @override
  Stream<List<DiscoveredDevice>> get scanResults => _scanResults.stream;

  @override
  Stream<bool> get isScanning => _isScanning.stream;

  @override
  Stream<Set<String>> get connectedIds => _connected.stream;

  @override
  Set<String> get connectedIdsNow => _connectedIds;

  @override
  Future<void> startScan({Duration timeout = const Duration(seconds: 12)}) async {
    await stopScan();
    _isScanning.add(true);
    final found = <DiscoveredDevice>[];
    final pool = [..._world]..shuffle(_rand);
    _scanResults.add(const []);
    // Reveal one device every ~350ms, like a real scan trickling in.
    _scanTimer = Timer.periodic(const Duration(milliseconds: 350), (t) {
      if (pool.isEmpty) return t.cancel();
      final d = pool.removeLast();
      found.add(
        DiscoveredDevice(id: d.id, name: d.name, rssi: d.rssi + _rand.nextInt(7) - 3, isLikelyLed: d.isLikelyLed),
      );
      found.sort((a, b) => b.rssi.compareTo(a.rssi));
      _scanResults.add(List.unmodifiable(found));
    });
    _scanTimeout = Timer(timeout, stopScan);
  }

  @override
  Future<void> stopScan() async {
    _scanTimer?.cancel();
    _scanTimeout?.cancel();
    _scanTimer = _scanTimeout = null;
    if (!_disposed) _isScanning.add(false);
  }

  @override
  Future<void> connect(String deviceId) async {
    if (_connectedIds.contains(deviceId)) return;
    await Future<void>.delayed(connectDelay);
    if (_disposed) return;
    _setConnected({..._connectedIds, deviceId});
  }

  @override
  Future<void> disconnect(String deviceId) async {
    _setConnected({..._connectedIds}..remove(deviceId));
  }

  void _setConnected(Set<String> ids) {
    _connectedIds = Set.unmodifiable(ids);
    if (!_disposed) _connected.add(_connectedIds);
  }

  @override
  Future<void> write(String deviceId, List<int> bytes) async {
    if (!_connectedIds.contains(deviceId)) {
      throw StateError('Mock device $deviceId is not connected');
    }
    writes.add((deviceId: deviceId, bytes: List.unmodifiable(bytes)));
    if (writes.length > 500) writes.removeRange(0, writes.length - 500);
    if (logWrites) debugPrint('[MockBLE] → $deviceId  ${hexFrame(bytes)}');
  }

  @override
  Future<void> dispose() async {
    await stopScan();
    _disposed = true;
    await Future.wait([_scanResults.close(), _isScanning.close(), _connected.close()]);
  }
}
