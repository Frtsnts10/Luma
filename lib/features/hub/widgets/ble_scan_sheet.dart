import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/ble/ble_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../providers/ble_providers.dart';
import '../../../providers/device_list_provider.dart';

Future<void> showBleScanSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => const BleScanSheet(),
);

/// Scans on open, stops on close. Filters to LED-looking devices by default.
class BleScanSheet extends ConsumerStatefulWidget {
  const BleScanSheet({super.key});

  @override
  ConsumerState<BleScanSheet> createState() => _BleScanSheetState();
}

class _BleScanSheetState extends ConsumerState<BleScanSheet> {
  late final BleService _ble = ref.read(bleServiceProvider);
  bool _showAll = false;
  String? _connectingId;

  @override
  void initState() {
    super.initState();
    _scan();
  }

  Future<void> _scan() async {
    try {
      await _ble.startScan();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Scan failed: $e')));
    }
  }

  @override
  void dispose() {
    _ble.stopScan();
    super.dispose();
  }

  Future<void> _add(DiscoveredDevice d) async {
    setState(() => _connectingId = d.id);
    final notifier = ref.read(deviceListProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    await notifier.add(d);
    final ok = ref.read(deviceListProvider).any((x) => x.id == d.id && x.isConnected);
    if (!mounted) return;
    nav.pop();
    messenger.showSnackBar(SnackBar(content: Text(ok ? '${d.name} added' : '${d.name} added — couldn\'t connect yet')));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final scanning = ref.watch(isScanningProvider).value ?? false;
    final all = ref.watch(scanResultsProvider).value ?? const <DiscoveredDevice>[];
    final saved = ref.watch(deviceListProvider).map((d) => d.id).toSet();
    final results = _showAll ? all : all.where((d) => d.isLikelyLed).toList();
    final hidden = all.length - results.length;

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.62,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      builder: (context, scroll) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 12, 4),
            child: Row(
              children: [
                Expanded(child: Text('Add a light', style: t.titleLarge)),
                if (scanning)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.scanning),
                    ),
                  )
                else
                  TextButton.icon(
                    onPressed: _scan,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Rescan'),
                  ),
              ],
            ),
          ),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 24),
            title: const Text('Show all Bluetooth devices'),
            subtitle: Text(
              _showAll
                  ? 'Showing everything nearby'
                  : 'Only LED / DMX / ELK controllers${hidden > 0 ? ' · $hidden hidden' : ''}',
              style: t.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
            value: _showAll,
            onChanged: (v) => setState(() => _showAll = v),
          ),
          const Divider(height: 1),
          Expanded(
            child: results.isEmpty
                ? _Empty(scanning: scanning)
                : ListView.builder(
                    controller: scroll,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: results.length,
                    itemBuilder: (context, i) {
                      final d = results[i];
                      final isSaved = saved.contains(d.id);
                      final busy = _connectingId == d.id;
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 2),
                        leading: Icon(
                          d.isLikelyLed ? Icons.lightbulb_rounded : Icons.bluetooth_rounded,
                          color: d.isLikelyLed ? AppColors.textPrimary : AppColors.textSecondary,
                        ),
                        title: Text(d.name),
                        subtitle: Text(d.id, style: t.bodySmall?.copyWith(color: AppColors.textSecondary)),
                        trailing: busy
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : isSaved
                            ? Text('Added', style: t.labelLarge?.copyWith(color: AppColors.connected))
                            : _Rssi(rssi: d.rssi),
                        enabled: !isSaved && _connectingId == null,
                        onTap: () => _add(d),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _Rssi extends StatelessWidget {
  const _Rssi({required this.rssi});

  final int rssi;

  @override
  Widget build(BuildContext context) {
    final icon = rssi > -60
        ? Icons.signal_cellular_alt_rounded
        : rssi > -75
        ? Icons.signal_cellular_alt_2_bar_rounded
        : Icons.signal_cellular_alt_1_bar_rounded;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('$rssi', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        const SizedBox(width: 4),
        Icon(icon, size: 18, color: AppColors.textSecondary),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.scanning});

  final bool scanning;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          scanning
              ? 'Looking for lights…\nMake sure your LED controller is powered on.'
              : 'No lights found.\nTry Rescan, or turn on "Show all".',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textSecondary, height: 1.5),
        ),
      ),
    );
  }
}
