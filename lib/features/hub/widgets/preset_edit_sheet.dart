import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/light_mode.dart';
import '../../../models/light_preset.dart';
import '../../../providers/device_list_provider.dart';
import '../../../providers/preset_provider.dart';
import '../../shared/pill_slider.dart';

Future<void> showPresetEditSheet(BuildContext context, LightPreset preset) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (_) => PresetEditSheet(preset: preset),
);

class PresetEditSheet extends ConsumerStatefulWidget {
  const PresetEditSheet({super.key, required this.preset});

  final LightPreset preset;

  @override
  ConsumerState<PresetEditSheet> createState() => _PresetEditSheetState();
}

class _PresetEditSheetState extends ConsumerState<PresetEditSheet> {
  late final _name = TextEditingController(text: widget.preset.name);
  late LightPreset _draft = widget.preset;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    ref.read(presetsProvider.notifier).save(_draft.copyWith(name: name.isEmpty ? widget.preset.name : name));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final favorites = ref.watch(favoritesProvider);
    final devices = ref.watch(deviceListProvider);
    final swatches = <Color>{
      for (final d in devices) d.color,
      ...favorites,
      if (_draft.color != null) _draft.color!,
    }.toList();

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Edit preset', style: t.titleLarge),
          const SizedBox(height: 20),
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          if (!_draft.powerOff) ...[
            const SizedBox(height: 24),
            Text('Effect', style: t.titleMedium),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _chip('Static color', _draft.modeId == null, () {
                  setState(
                    () => _draft = _draft.copyWith(modeId: () => null, color: () => _draft.color ?? favorites.first),
                  );
                }),
                for (final m in kLightModes)
                  _chip(
                    m.name,
                    _draft.modeId == m.id,
                    () => setState(() => _draft = _draft.copyWith(modeId: () => m.id)),
                  ),
              ],
            ),
            if (_draft.modeId == null) ...[
              const SizedBox(height: 24),
              Text('Color', style: t.titleMedium),
              const SizedBox(height: 4),
              Text(
                'Includes your favorites and each device\'s current color.',
                style: t.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final c in swatches)
                    GestureDetector(
                      onTap: () => setState(() => _draft = _draft.copyWith(color: () => c)),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(color: _draft.color == c ? Colors.white : Colors.transparent, width: 3),
                        ),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            LabeledSlider(
              icon: Icons.light_mode_rounded,
              label: 'Brightness',
              readout: '${_draft.brightness}%',
              slider: PillSlider(
                value: (_draft.brightness - 1) / 99,
                colors: [Colors.white.withValues(alpha: 0.25), AppColors.readableAccent(_draft.color ?? Colors.white)],
                onChanged: (v) => setState(() => _draft = _draft.copyWith(brightness: 1 + (v * 99).round())),
              ),
            ),
          ],
          const SizedBox(height: 28),
          FilledButton(
            onPressed: _save,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              shape: const StadiumBorder(),
              backgroundColor: AppColors.textPrimary,
              foregroundColor: AppColors.background,
            ),
            child: const Text('Save preset'),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) => ChoiceChip(
    label: Text(label),
    selected: selected,
    showCheckmark: false,
    shape: const StadiumBorder(),
    backgroundColor: AppColors.surface,
    selectedColor: AppColors.textPrimary,
    side: const BorderSide(color: AppColors.borderSubtle),
    labelStyle: TextStyle(color: selected ? AppColors.background : AppColors.textPrimary),
    onSelected: (_) => onTap(),
  );
}
