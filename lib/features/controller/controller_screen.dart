import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../models/led_device.dart';
import '../../providers/controller_provider.dart';
import '../../providers/device_list_provider.dart';
import '../hub/widgets/device_settings_sheet.dart';
import 'widgets/ambient_header.dart';
import 'widgets/color_tab.dart';
import 'widgets/modes_tab.dart';

/// Screen 2 — Light Controller: persistent glow header + Color | Modes.
class ControllerScreen extends ConsumerWidget {
  const ControllerScreen({super.key, required this.deviceId});

  final String deviceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(deviceProvider(deviceId));
    if (d == null) {
      return Scaffold(
        body: Center(
          child: TextButton(onPressed: () => context.go('/'), child: const Text('Device not found · Back to Hub')),
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          Positioned(top: 0, left: 0, right: 0, height: 360, child: AmbientGlow(device: d)),
          SafeArea(
            bottom: false,
            child: Column(
              children: [
                AmbientHeader(device: d, onTitleLongPress: () => showDeviceSettingsSheet(context, d.id)),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: _Segmented(
                    value: d.activeTab,
                    accent: deviceAccent(d),
                    onChanged: (tab) => ref.read(ledControllerProvider).setTab(d.id, tab),
                  ),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    switchInCurve: Curves.easeOut,
                    child: switch (d.activeTab) {
                      ControllerTab.color => ColorTab(key: const ValueKey('color'), device: d),
                      ControllerTab.modes => ModesTab(key: const ValueKey('modes'), device: d),
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Two-segment pill control with a sliding accent indicator.
class _Segmented extends StatelessWidget {
  const _Segmented({required this.value, required this.accent, required this.onChanged});

  final ControllerTab value;
  final Color accent;
  final ValueChanged<ControllerTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final a = AppColors.readableAccent(accent);
    const tabs = [
      (ControllerTab.color, 'Color', Icons.palette_rounded),
      (ControllerTab.modes, 'Modes', Icons.auto_awesome_rounded),
    ];
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceGlass,
        borderRadius: BorderRadius.circular(AppColors.radiusPill),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: value == ControllerTab.color ? Alignment.centerLeft : Alignment.centerRight,
            child: FractionallySizedBox(
              widthFactor: 0.5,
              heightFactor: 1,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                decoration: BoxDecoration(
                  color: a,
                  borderRadius: BorderRadius.circular(AppColors.radiusPill),
                  boxShadow: AppColors.glow(a, intensity: 0.4),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (final (tab, label, icon) in tabs)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: value == tab,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (tab == value) return;
                        HapticFeedback.selectionClick();
                        onChanged(tab);
                      },
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(icon, size: 18, color: value == tab ? AppColors.onColor(a) : AppColors.textSecondary),
                            const SizedBox(width: 6),
                            Text(
                              label,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: value == tab ? AppColors.onColor(a) : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
