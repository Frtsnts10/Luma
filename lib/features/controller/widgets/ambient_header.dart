import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_colors.dart';
import '../../../models/led_device.dart';
import '../../../models/light_mode.dart';
import '../../../providers/controller_provider.dart';
import '../../shared/power_toggle.dart';

/// The device's "current light" colour (mode preview or static colour).
Color deviceAccent(LedDevice d) => lightModeById(d.activeModeId)?.preview.first ?? d.color;

/// Radial glow painted behind the header; fades with brightness / power.
class AmbientGlow extends StatelessWidget {
  const AmbientGlow({super.key, required this.device});

  final LedDevice device;

  @override
  Widget build(BuildContext context) {
    final strength = device.isOn ? 0.25 + 0.45 * (device.brightness / 100) : 0.0;
    return IgnorePointer(
      child: TweenAnimationBuilder<Color?>(
        tween: ColorTween(end: deviceAccent(device)),
        duration: const Duration(milliseconds: 350),
        builder: (context, c, _) => AnimatedOpacity(
          duration: const Duration(milliseconds: 300),
          opacity: strength,
          child: Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -1.1),
                radius: 1.1,
                colors: [c ?? Colors.transparent, (c ?? Colors.transparent).withValues(alpha: 0)],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Back · name/status · power.
class AmbientHeader extends ConsumerWidget {
  const AmbientHeader({super.key, required this.device, this.onTitleLongPress});

  final LedDevice device;
  final VoidCallback? onTitleLongPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final status = device.isConnecting
        ? 'Connecting…'
        : device.isConnected
        ? (device.isOn ? 'On · ${device.brightness}%' : 'Off')
        : 'Offline';
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Back',
            onPressed: () => context.canPop() ? context.pop() : context.go('/'),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          ),
          Expanded(
            child: GestureDetector(
              onLongPress: onTitleLongPress,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(device.displayName, style: t.titleLarge, maxLines: 1, overflow: TextOverflow.ellipsis),
                  Text(status, style: t.bodySmall?.copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
          ),
          PowerToggle(
            value: device.isOn,
            accent: deviceAccent(device),
            onChanged: (v) => ref.read(ledControllerProvider).setPower(device.id, v),
          ),
        ],
      ),
    );
  }
}
