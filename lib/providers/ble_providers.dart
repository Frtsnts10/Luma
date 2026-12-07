import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/ble/ble_service.dart';
import '../core/ble/flutter_blue_service.dart';
import '../core/ble/led_protocol.dart';
import '../core/ble/mock_ble_service.dart';
import '../core/storage/local_storage.dart';

/// Default BLE mode on first launch. Mock is ON until real UUIDs / frames are
/// verified on hardware (docs/ble-protocol.md §3). Toggle at runtime from the
/// Hub's settings sheet; the choice is persisted.
const bool kUseMockBle = true;

/// Overridden in main() with the already-loaded instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

final localStorageProvider = Provider<LocalStorage>((ref) => LocalStorage(ref.watch(sharedPreferencesProvider)));

class UseMockBleNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(localStorageProvider).useMockBle ?? kUseMockBle;

  Future<void> set(bool value) async {
    if (value == state) return;
    await ref.read(localStorageProvider).setUseMockBle(value);
    state = value;
  }
}

final useMockBleProvider = NotifierProvider<UseMockBleNotifier, bool>(UseMockBleNotifier.new);

final ledProtocolProvider = Provider<LedProtocolAdapter>((ref) => const LedProtocol());

/// Swapped (and the old one disposed) whenever the mock toggle changes.
final bleServiceProvider = Provider<BleService>((ref) {
  final BleService service = ref.watch(useMockBleProvider)
      ? MockBleService()
      : FlutterBlueService(protocol: ref.watch(ledProtocolProvider));
  ref.onDispose(service.dispose);
  return service;
});

final adapterStatusProvider = StreamProvider<BleAdapterStatus>((ref) => ref.watch(bleServiceProvider).adapterStatus);

final isScanningProvider = StreamProvider<bool>((ref) => ref.watch(bleServiceProvider).isScanning);

final scanResultsProvider = StreamProvider<List<DiscoveredDevice>>((ref) => ref.watch(bleServiceProvider).scanResults);
