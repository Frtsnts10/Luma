import 'package:material_ui/material_ui.dart';

/// OLED dark-first design tokens (see CLAUDE.md → Design System).
abstract final class AppColors {
  static const background = Color(0xFF050507);
  static const surface = Color(0xFF121216);
  static const surfaceGlass = Color(0xD9121216); // 85% opacity
  static const surfaceElevated = Color(0xFF1C1C22);
  static const borderSubtle = Color(0x14FFFFFF); // rgba(255,255,255,0.08)

  static const textPrimary = Color(0xFFF5F5F7);
  static const textSecondary = Color(0xFF8E8E93);

  static const connected = Color(0xFF34C759);
  static const scanning = Color(0xFFFF9F0A);
  static const offline = Color(0xFFFF453A);

  static const radiusCard = 24.0;
  static const radiusTile = 16.0;
  static const radiusPill = 999.0;

  /// Soft outer glow used for cards, tiles and thumbs tinted by the active
  /// device colour. [intensity] 0..1 scales spread and opacity.
  static List<BoxShadow> glow(Color color, {double intensity = 1}) {
    if (intensity <= 0) return const [];
    return [
      BoxShadow(
        color: color.withValues(alpha: 0.45 * intensity),
        blurRadius: 28 * intensity,
        spreadRadius: -6,
      ),
      BoxShadow(
        color: color.withValues(alpha: 0.18 * intensity),
        blurRadius: 60 * intensity,
        spreadRadius: -4,
      ),
    ];
  }

  /// A colour guaranteed to be readable as an accent on near-black: very dark
  /// device colours (e.g. deep red at night) are lifted so tracks stay visible.
  static Color readableAccent(Color c) {
    final hsv = HSVColor.fromColor(c);
    if (hsv.value >= 0.55) return c;
    return hsv.withValue(0.55).toColor();
  }

  /// Text/icon colour to place on top of [background].
  static Color onColor(Color background) => background.computeLuminance() > 0.5 ? const Color(0xFF0A0A0C) : textPrimary;
}
