import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/light_mode.dart';
import '../../../models/light_preset.dart';
import '../../../providers/controller_provider.dart';
import '../../../providers/preset_provider.dart';
import 'preset_edit_sheet.dart';

/// Horizontal preset chips. Tap → apply to all devices; long-press → edit.
class QuickPresetsBar extends ConsumerWidget {
  const QuickPresetsBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final presets = ref.watch(presetsProvider);
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: presets.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) => _PresetChip(preset: presets[i]),
      ),
    );
  }
}

class _PresetChip extends ConsumerWidget {
  const _PresetChip({required this.preset});

  final LightPreset preset;

  Future<void> _apply(BuildContext context, WidgetRef ref) async {
    HapticFeedback.lightImpact();
    final messenger = ScaffoldMessenger.of(context);
    final n = await ref.read(ledControllerProvider).applyPreset(preset);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 1400),
          content: Text(
            n == 0 ? '${preset.name} saved — no devices connected' : '${preset.name} → $n device${n == 1 ? '' : 's'}',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = lightModeById(preset.modeId);
    final Widget leading;
    if (preset.powerOff) {
      leading = const Icon(Icons.power_settings_new_rounded, size: 16, color: AppColors.textSecondary);
    } else {
      final colors = mode?.preview ?? [preset.color ?? Colors.white, preset.color ?? Colors.white];
      leading = Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: SweepGradient(colors: [...colors, colors.first]),
          boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.5), blurRadius: 8)],
        ),
      );
    }

    return Semantics(
      button: true,
      hint: 'Long press to edit',
      child: Material(
        color: AppColors.surfaceElevated,
        shape: const StadiumBorder(side: BorderSide(color: AppColors.borderSubtle)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => _apply(context, ref),
          onLongPress: () {
            HapticFeedback.mediumImpact();
            showPresetEditSheet(context, preset);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                leading,
                const SizedBox(width: 8),
                Text(preset.name, style: Theme.of(context).textTheme.labelLarge),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
