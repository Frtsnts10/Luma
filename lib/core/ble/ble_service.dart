import 'package:material_ui/material_ui.dart' show immutable;

enum BleAdapterStatus { unknown, unavailable, unauthorized, off, on }

@immutable
class DiscoveredDevice {
  const DiscoveredDevice({required this.id, required this.name, required this.rssi, required this.isLikelyLed});

  final String id;
  final String name;
  final int rssi;

  /// Name prefix (`LED`, `DMX`, `ELK`…) or advertised service UUID matched.
  final bool isLikelyLed;
}

/// Name prefixes treated as LED controllers by the scan filter.
const kLedNamePrefixes = ['LED', 'DMX', 'ELK', 'MELK', 'LEDBLE', 'LOTUS'];

bool looksLikeLedName(String name) {
  final n = name.trim().toUpperCase();
  return kLedNamePrefixes.any(n.startsWith) || n.contains('DMX');
}

/// BLE transport (CLAUDE.md "BleManager"). Knows nothing about LED byte frames;
/// see `LedProtocolAdapter` for that.
abstract class BleService {
  bool get isMock;

  Stream<BleAdapterStatus> get adapterStatus;

  /// Emits the full, de-duplicated result list on every change.
  Stream<List<DiscoveredDevice>> get scanResults;
  Stream<bool> get isScanning;

  /// Set of currently connected device ids; emits on every change.
  Stream<Set<String>> get connectedIds;
  Set<String> get connectedIdsNow;

  Future<void> startScan({Duration timeout = const Duration(seconds: 12)});
  Future<void> stopScan();

  /// Connects and resolves the write characteristic. Throws on failure.
  Future<void> connect(String deviceId);
  Future<void> disconnect(String deviceId);

  /// Writes a raw frame. Implementations use write-without-response when the
  /// characteristic supports it.
  Future<void> write(String deviceId, List<int> bytes);

  Future<void> dispose();
}
