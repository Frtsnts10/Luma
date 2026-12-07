import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/color_utils.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/led_device.dart';
import '../../../providers/controller_provider.dart';
import '../../../providers/preset_provider.dart';
import '../../shared/pill_slider.dart';
import 'color_wheel.dart';

/// Tab 1: HSV wheel, warm↔cool white, brightness, favorites.
class ColorTab extends ConsumerStatefulWidget {
  const ColorTab({super.key, required this.device});

  final LedDevice device;

  @override
  ConsumerState<ColorTab> createState() => _ColorTabState();
}

class _ColorTabState extends ConsumerState<ColorTab> {
  double _cct = 0.4; // 0 = 2700K warm, 1 = 6500K cool

  static final _cctColors = [for (var i = 0; i <= 6; i++) kelvinToColor(kCctMin + (kCctMax - kCctMin) * i / 6)];

  double get _kelvin => kCctMin + (kCctMax - kCctMin) * _cct;

  @override
  Widget build(BuildContext context) {
    final d = widget.device;
    final ctrl = ref.read(ledControllerProvider);
    final favorites = ref.watch(favoritesProvider);
    final accent = AppColors.readableAccent(d.color);
    final t = Theme.of(context).textTheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 40),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300, maxHeight: 300),
            child: AspectRatio(
              aspectRatio: 1,
              child: ColorWheel(color: d.color, onChanged: (c) => ctrl.setColor(d.id, c)),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppColors.radiusPill),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(color: d.color, shape: BoxShape.circle),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    d.activeModeId == null ? colorToHex(d.color) : 'Effect running · pick a color',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: t.labelLarge?.copyWith(fontFeatures: AppTheme.tabular, letterSpacing: 0.5),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 28),
        LabeledSlider(
          icon: Icons.thermostat_rounded,
          label: 'Warm ↔ Cool white',
          readout: '${(_kelvin / 100).round() * 100}K',
          slider: PillSlider(
            value: _cct,
            colors: _cctColors,
            fullTrackGradient: true,
            semanticLabel: 'White color temperature',
            semanticValue: '${_kelvin.round()} kelvin',
            onChanged: (v) {
              setState(() => _cct = v);
              ctrl.setColor(d.id, kelvinToColor(_kelvin));
            },
          ),
        ),
        const SizedBox(height: 24),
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
        const SizedBox(height: 28),
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Row(
            children: [
              Text('Favorites', style: t.labelLarge?.copyWith(color: AppColors.textSecondary)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Hold to save current',
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.bodySmall?.copyWith(color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ),
        LayoutBuilder(
          builder: (context, box) {
            const gap = 10.0;
            final size = ((box.maxWidth - gap * (favorites.length - 1)) / favorites.length).clamp(28.0, 48.0);
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 0; i < favorites.length; i++)
                  _Swatch(
                    color: favorites[i],
                    size: size,
                    selected: d.activeModeId == null && favorites[i] == d.color,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      ctrl.setColor(d.id, favorites[i]);
                    },
                    onLongPress: () {
                      HapticFeedback.mediumImpact();
                      ref.read(favoritesProvider.notifier).setAt(i, d.color);
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            duration: const Duration(milliseconds: 1200),
                            content: Text('Saved ${colorToHex(d.color)} to favorite ${i + 1}'),
                          ),
                        );
                    },
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.size,
    required this.selected,
    required this.onTap,
    required this.onLongPress,
  });

  final Color color;
  final double size;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Favorite color ${colorToHex(color)}',
      hint: 'Long press to replace with current color',
      child: GestureDetector(
        onTap: onTap,
        onLongPress: onLongPress,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(color: selected ? Colors.white : Colors.transparent, width: 3),
            boxShadow: selected ? [BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: 14)] : null,
          ),
        ),
      ),
    );
  }
}
