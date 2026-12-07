import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Large, instant power pill (48dp+ hit target).
class PowerToggle extends StatelessWidget {
  const PowerToggle({super.key, required this.value, required this.accent, required this.onChanged});

  final bool value;
  final Color accent;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final on = AppColors.readableAccent(accent);
    return Semantics(
      toggled: value,
      button: true,
      label: 'Power',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.lightImpact();
          onChanged(!value);
        },
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: 56,
            height: 34,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: value ? on : AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(AppColors.radiusPill),
              border: Border.all(color: value ? Colors.transparent : AppColors.borderSubtle),
              boxShadow: value ? AppColors.glow(on, intensity: 0.5) : null,
            ),
            child: AnimatedAlign(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: value ? Colors.white : AppColors.textSecondary,
                ),
                child: Icon(Icons.power_settings_new_rounded, size: 16, color: value ? on : AppColors.surfaceElevated),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
