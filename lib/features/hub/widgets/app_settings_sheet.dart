import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../providers/ble_providers.dart';
import '../../../providers/preset_provider.dart';

Future<void> showAppSettingsSheet(BuildContext context) =>
    showModalBottomSheet<void>(context: context, useSafeArea: true, builder: (_) => const AppSettingsSheet());

/// Minimal app settings: Mock BLE toggle (CLAUDE.md rule #2) + preset reset.
class AppSettingsSheet extends ConsumerWidget {
  const AppSettingsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final mock = ref.watch(useMockBleProvider);
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text('Settings', style: t.titleLarge),
          ),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 24),
            secondary: const Icon(Icons.developer_mode_rounded),
            title: const Text('Mock BLE mode'),
            subtitle: Text(
              mock
                  ? 'Simulated lights — no hardware needed. Frames are printed to the debug console.'
                  : 'Using real Bluetooth. Saved mock devices are kept separately.',
              style: t.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
            value: mock,
            onChanged: (v) => ref.read(useMockBleProvider.notifier).set(v),
          ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 24),
            leading: const Icon(Icons.restart_alt_rounded),
            title: const Text('Reset quick presets'),
            onTap: () {
              ref.read(presetsProvider.notifier).resetDefaults();
              Navigator.pop(context);
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
            child: Text(
              'Protocol: 9-byte 7E…EF frames (placeholder — verify per docs/ble-protocol.md)',
              style: t.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
