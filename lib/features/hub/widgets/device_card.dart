import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../models/led_device.dart';
import '../../../models/light_mode.dart';
import '../../../providers/controller_provider.dart';
import '../../../providers/device_list_provider.dart';
import '../../shared/pill_slider.dart';
import '../../shared/power_toggle.dart';
import 'device_settings_sheet.dart';

/// Hub card: glowing border in the device colour (dimmed when OFF), instant
/// power toggle, inline brightness. Tap → controller; long-press → settings.
class DeviceCard extends ConsumerWidget {
  const DeviceCard({super.key, required this.deviceId});

  final String deviceId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(deviceProvider(deviceId));
    if (d == null) return const SizedBox.shrink();
    final ctrl = ref.read(ledControllerProvider);
    final t = Theme.of(context).textTheme;

    final mode = lightModeById(d.activeModeId);
    final accent = AppColors.readableAccent(mode?.preview.first ?? d.color);
    final lit = d.isOn;
    final glowIntensity = lit ? 0.35 + 0.65 * (d.brightness / 100) : 0.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppColors.radiusCard),
        border: Border.all(color: lit ? accent.withValues(alpha: 0.75) : AppColors.borderSubtle, width: 1.5),
        boxShadow: AppColors.glow(accent, intensity: glowIntensity * 0.8),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppColors.radiusCard),
          onTap: () => context.push('/device/${d.id}'),
          onLongPress: () {
            HapticFeedback.mediumImpact();
            showDeviceSettingsSheet(context, d.id);
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 10, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _ColorOrb(device: d, mode: mode),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  d.displayName,
                                  style: t.titleMedium,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              _Badge(label: d.pinOrder.label),
                            ],
                          ),
                          const SizedBox(height: 3),
                          _StatusLine(device: d, mode: mode),
                        ],
                      ),
                    ),
                    PowerToggle(value: d.isOn, accent: accent, onChanged: (v) => ctrl.setPower(d.id, v)),
                  ],
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.light_mode_rounded,
                        size: 18,
                        color: lit ? AppColors.textSecondary : AppColors.textSecondary.withValues(alpha: 0.4),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PillSlider(
                          height: 32,
                          value: (d.brightness - 1) / 99,
                          enabled: lit,
                          colors: [accent.withValues(alpha: 0.35), accent],
                          semanticLabel: '${d.displayName} brightness',
                          semanticValue: '${d.brightness}%',
                          onChanged: (v) => ctrl.setBrightness(d.id, 1 + (v * 99).round()),
                        ),
                      ),
                      SizedBox(
                        width: 48,
                        child: Text(
                          '${d.brightness}%',
                          textAlign: TextAlign.right,
                          style: t.labelLarge?.copyWith(
                            fontFeatures: AppTheme.tabular,
                            color: lit ? AppColors.textPrimary : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ColorOrb extends StatelessWidget {
  const _ColorOrb({required this.device, required this.mode});

  final LedDevice device;
  final LightMode? mode;

  @override
  Widget build(BuildContext context) {
    final colors = mode?.preview ?? [device.color, device.color];
    final on = device.isOn;
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: on ? 1 : 0.3,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: SweepGradient(colors: [...colors, colors.first]),
          boxShadow: on ? [BoxShadow(color: colors.first.withValues(alpha: 0.6), blurRadius: 16)] : null,
        ),
        child: mode != null ? Icon(mode!.icon, size: 18, color: Colors.white) : null,
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.device, required this.mode});

  final LedDevice device;
  final LightMode? mode;

  @override
  Widget build(BuildContext context) {
    final (dot, text) = device.isConnecting
        ? (AppColors.scanning, 'Connecting…')
        : device.isConnected
        ? (AppColors.connected, !device.isOn ? 'Off' : (mode?.name ?? 'Static color'))
        : (AppColors.offline, 'Offline · tap pill to retry');
    return Row(
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(shape: BoxShape.circle, color: dot),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppColors.radiusPill),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: AppColors.textSecondary, letterSpacing: 0.6, fontWeight: FontWeight.w700),
      ),
    );
  }
}
