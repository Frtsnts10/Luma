import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/led_device.dart';
import '../../../models/light_mode.dart';
import '../../../providers/controller_provider.dart';
import '../../shared/pill_slider.dart';

/// Tab 2: 2-column effect grid + sticky speed / brightness panel.
class ModesTab extends ConsumerWidget {
  const ModesTab({super.key, required this.device});

  final LedDevice device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = device;
    final ctrl = ref.read(ledControllerProvider);
    final modes = kLightModes.where((m) => !m.isHidden).toList();
    final active = lightModeById(d.activeModeId);
    final accent = AppColors.readableAccent(active?.preview.first ?? d.color);

    return Column(
      children: [
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.45,
            ),
            itemCount: modes.length,
            itemBuilder: (context, i) {
              final m = modes[i];
              return _ModeTile(
                mode: m,
                active: d.activeModeId == m.id && d.isOn,
                onTap: () {
                  HapticFeedback.selectionClick();
                  ctrl.setMode(d.id, m.id);
                },
              );
            },
          ),
        ),
        // Sticky control panel.
        Container(
          padding: EdgeInsets.fromLTRB(24, 20, 24, 20 + MediaQuery.paddingOf(context).bottom),
          decoration: const BoxDecoration(
            color: AppColors.surfaceGlass,
            borderRadius: BorderRadius.vertical(top: Radius.circular(AppColors.radiusCard)),
            border: Border(top: BorderSide(color: AppColors.borderSubtle)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LabeledSlider(
                icon: Icons.speed_rounded,
                label: 'Speed',
                readout: '${d.speed}%',
                slider: PillSlider(
                  value: (d.speed - 1) / 99,
                  colors: [accent.withValues(alpha: 0.3), accent],
                  semanticLabel: 'Effect speed',
                  semanticValue: '${d.speed}%',
                  onChanged: (v) => ctrl.setSpeed(d.id, 1 + (v * 99).round()),
                ),
              ),
              const SizedBox(height: 18),
              LabeledSlider(
                icon: Icons.light_mode_rounded,
                label: 'Brightness',
                readout: '${d.brightness}%',
                slider: PillSlider(
                  value: (d.brightness - 1) / 99,
                  colors: [accent.withValues(alpha: 0.3), accent],
                  semanticLabel: 'Brightness',
                  semanticValue: '${d.brightness}%',
                  onChanged: (v) => ctrl.setBrightness(d.id, 1 + (v * 99).round()),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({required this.mode, required this.active, required this.onTap});

  final LightMode mode;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.readableAccent(mode.preview.first);
    final colors = mode.preview.length == 1 ? [mode.preview.first, mode.preview.first] : mode.preview;
    return Semantics(
      button: true,
      selected: active,
      label: '${mode.name} effect',
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppColors.radiusTile),
          border: Border.all(color: active ? accent : AppColors.borderSubtle, width: active ? 2 : 1),
          boxShadow: active ? AppColors.glow(accent, intensity: 0.7) : null,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppColors.radiusTile),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(colors: colors),
                        ),
                        child: Icon(mode.icon, size: 18, color: Colors.white),
                      ),
                      const Spacer(),
                      if (active) Icon(Icons.graphic_eq_rounded, size: 18, color: accent),
                    ],
                  ),
                  const Spacer(),
                  Text(mode.name, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  // Preview strip.
                  Container(
                    height: 4,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(2),
                      gradient: LinearGradient(colors: [for (final c in colors) c.withValues(alpha: active ? 1 : 0.5)]),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
