import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../providers/ble_providers.dart';
import '../../providers/device_list_provider.dart';
import 'widgets/app_settings_sheet.dart';
import 'widgets/ble_scan_sheet.dart';
import 'widgets/ble_status_pill.dart';
import 'widgets/device_card.dart';
import 'widgets/quick_presets_bar.dart';

/// Screen 1 — Device Hub.
class HubScreen extends ConsumerWidget {
  const HubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    // Watch only the ids so cards rebuild themselves, not the whole list.
    // (Joined string → value equality, so brightness drags don't rebuild this.)
    final idsKey = ref.watch(deviceListProvider.select((l) => l.map((d) => d.id).join('\n')));
    final ids = idsKey.isEmpty ? const <String>[] : idsKey.split('\n');
    final connected = ref.watch(deviceListProvider.select((l) => l.where((d) => d.isConnected).length));
    final mock = ref.watch(useMockBleProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Settings',
                      onPressed: () => showAppSettingsSheet(context),
                      icon: const Icon(Icons.tune_rounded, color: AppColors.textSecondary),
                    ),
                    const Expanded(child: Center(child: BleStatusPill())),
                    IconButton(
                      tooltip: 'Add a light',
                      onPressed: () => showBleScanSheet(context),
                      style: IconButton.styleFrom(backgroundColor: AppColors.surfaceElevated),
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'My Lights',
                      style: t.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.8),
                    ),
                    if (mock) ...[
                      const SizedBox(width: 10),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Tooltip(
                          message: 'Mock BLE mode — change in Settings',
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.scanning.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(AppColors.radiusPill),
                            ),
                            child: Text(
                              'MOCK',
                              style: t.labelSmall?.copyWith(
                                color: AppColors.scanning,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(child: _SectionLabel('Quick presets')),
            const SliverToBoxAdapter(child: QuickPresetsBar()),
            SliverToBoxAdapter(
              child: _SectionLabel('Devices', trailing: ids.isEmpty ? null : '$connected of ${ids.length} connected'),
            ),
            if (ids.isEmpty)
              SliverFillRemaining(hasScrollBody: false, child: _EmptyHub(onAdd: () => showBleScanSheet(context)))
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 40),
                sliver: SliverList.separated(
                  itemCount: ids.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (_, i) => DeviceCard(key: ValueKey(ids[i]), deviceId: ids[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label, {this.trailing});

  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.textSecondary);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 10),
      child: Row(
        children: [
          Text(label.toUpperCase(), style: style?.copyWith(letterSpacing: 1.2, fontSize: 12)),
          const Spacer(),
          if (trailing != null) Text(trailing!, style: style?.copyWith(fontSize: 12)),
        ],
      ),
    );
  }
}

class _EmptyHub extends StatelessWidget {
  const _EmptyHub({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.lightbulb_outline_rounded, size: 48, color: AppColors.textSecondary),
          const SizedBox(height: 16),
          Text('No lights yet', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 6),
          const Text(
            'Power on your LED DMX controller, then add it.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add a light'),
            style: FilledButton.styleFrom(
              shape: const StadiumBorder(),
              backgroundColor: AppColors.textPrimary,
              foregroundColor: AppColors.background,
            ),
          ),
        ],
      ),
    );
  }
}
