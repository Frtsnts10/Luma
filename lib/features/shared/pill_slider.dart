import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';

/// Thick, rounded slider with a gradient fill. Used for brightness, speed and
/// CCT. Values are 0..1; callers map to their own ranges.
class PillSlider extends StatefulWidget {
  const PillSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.onChangeEnd,
    required this.colors,
    this.fullTrackGradient = false,
    this.height = 40,
    this.semanticLabel,
    this.semanticValue,
    this.enabled = true,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;

  /// Fill gradient colours (1 colour = solid).
  final List<Color> colors;

  /// When true the gradient spans the whole track (CCT); otherwise it is a
  /// fill from the left up to the thumb (brightness / speed).
  final bool fullTrackGradient;
  final double height;
  final String? semanticLabel;
  final String? semanticValue;
  final bool enabled;

  @override
  State<PillSlider> createState() => _PillSliderState();
}

class _PillSliderState extends State<PillSlider> {
  bool _dragging = false;

  double _valueFromDx(double dx, double width) {
    final pad = widget.height / 2;
    return ((dx - pad) / (width - 2 * pad)).clamp(0.0, 1.0);
  }

  void _step(double delta) {
    final v = (widget.value + delta).clamp(0.0, 1.0);
    widget.onChanged(v);
    widget.onChangeEnd?.call(v);
  }

  void _update(double dx, double width) {
    final v = _valueFromDx(dx, width);
    if ((v == 0 || v == 1) && v != widget.value) HapticFeedback.selectionClick();
    widget.onChanged(v);
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors.length == 1 ? [widget.colors.first, widget.colors.first] : widget.colors;
    return Semantics(
      slider: true,
      label: widget.semanticLabel,
      value: widget.semanticValue ?? '${(widget.value * 100).round()}%',
      increasedValue: '${((widget.value + 0.05).clamp(0, 1) * 100).round()}%',
      decreasedValue: '${((widget.value - 0.05).clamp(0, 1) * 100).round()}%',
      onIncrease: () => _step(0.05),
      onDecrease: () => _step(-0.05),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: widget.enabled ? (d) => _update(d.localPosition.dx, w) : null,
            onTapUp: widget.enabled ? (d) => widget.onChangeEnd?.call(_valueFromDx(d.localPosition.dx, w)) : null,
            onHorizontalDragStart: widget.enabled ? (d) => setState(() => _dragging = true) : null,
            onHorizontalDragUpdate: widget.enabled ? (d) => _update(d.localPosition.dx, w) : null,
            onHorizontalDragEnd: widget.enabled
                ? (_) {
                    setState(() => _dragging = false);
                    widget.onChangeEnd?.call(widget.value);
                  }
                : null,
            child: SizedBox(
              height: widget.height,
              width: w,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _PillSliderPainter(
                    value: widget.value,
                    colors: colors,
                    fullTrack: widget.fullTrackGradient,
                    active: _dragging,
                    enabled: widget.enabled,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PillSliderPainter extends CustomPainter {
  _PillSliderPainter({
    required this.value,
    required this.colors,
    required this.fullTrack,
    required this.active,
    required this.enabled,
  });

  final double value;
  final List<Color> colors;
  final bool fullTrack;
  final bool active;
  final bool enabled;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.height / 2;
    final track = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(r));
    final thumbX = r + value * (size.width - 2 * r);
    final opacity = enabled ? 1.0 : 0.35;

    // Track background.
    canvas.drawRRect(track, Paint()..color = AppColors.surfaceElevated);

    final shader = LinearGradient(colors: [for (final c in colors) c.withValues(alpha: opacity)])
        .createShader(Offset.zero & size);
    if (fullTrack) {
      canvas.drawRRect(track, Paint()..shader = shader);
    } else {
      final fill = RRect.fromLTRBR(0, 0, thumbX + r, size.height, Radius.circular(r));
      canvas.save();
      canvas.clipRRect(track);
      canvas.drawRRect(fill, Paint()..shader = shader);
      canvas.restore();
    }

    // Thumb.
    final thumbR = r - 5 + (active ? 2 : 0);
    final center = Offset(thumbX, size.height / 2);
    canvas.drawCircle(
      center,
      thumbR + 4,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(center, thumbR, Paint()..color = AppColors.textPrimary.withValues(alpha: opacity));
  }

  @override
  bool shouldRepaint(_PillSliderPainter old) =>
      old.value != value ||
      old.active != active ||
      old.enabled != enabled ||
      old.fullTrack != fullTrack ||
      !listEquals(old.colors, colors);
}

/// Icon + label + tabular readout above a [PillSlider].
class LabeledSlider extends StatelessWidget {
  const LabeledSlider({
    super.key,
    required this.icon,
    required this.label,
    required this.readout,
    required this.slider,
  });

  final IconData icon;
  final String label;
  final String readout;
  final Widget slider;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, right: 4, bottom: 8),
          child: Row(
            children: [
              Icon(icon, size: 18, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.labelLarge?.copyWith(color: AppColors.textSecondary),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                readout,
                style: t.labelLarge?.copyWith(fontFeatures: AppTheme.tabular, color: AppColors.textPrimary),
              ),
            ],
          ),
        ),
        slider,
      ],
    );
  }
}
