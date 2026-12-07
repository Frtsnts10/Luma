import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Smooth HSV wheel: angle = hue, distance from centre = saturation, V = 1.
///
/// The wheel itself is painted once (RepaintBoundary); only the thumb layer
/// repaints during a drag, which keeps dragging at 60fps.
class ColorWheel extends StatefulWidget {
  const ColorWheel({super.key, required this.color, required this.onChanged, this.onChangeEnd});

  final Color color;
  final ValueChanged<Color> onChanged;
  final VoidCallback? onChangeEnd;

  @override
  State<ColorWheel> createState() => _ColorWheelState();
}

class _ColorWheelState extends State<ColorWheel> {
  late double _hue;
  late double _sat;
  bool _dragging = false;
  int _lastHapticBucket = -1;

  @override
  void initState() {
    super.initState();
    _syncFrom(widget.color);
  }

  @override
  void didUpdateWidget(ColorWheel old) {
    super.didUpdateWidget(old);
    // External changes (favorites, CCT, presets) move the thumb — but never
    // fight the user's finger mid-drag.
    if (!_dragging && old.color != widget.color) _syncFrom(widget.color);
  }

  void _syncFrom(Color c) {
    final hsv = HSVColor.fromColor(c);
    _hue = hsv.hue;
    _sat = hsv.saturation;
  }

  void _handle(Offset local, double size) {
    final center = Offset(size / 2, size / 2);
    final v = local - center;
    final radius = size / 2;
    final hue = (math.atan2(v.dy, v.dx) * 180 / math.pi + 360) % 360;
    final sat = (v.distance / radius).clamp(0.0, 1.0);

    final bucket = (hue / 15).floor(); // tick every 15° of hue
    if (bucket != _lastHapticBucket) {
      _lastHapticBucket = bucket;
      HapticFeedback.selectionClick();
    }

    setState(() {
      _hue = hue;
      _sat = sat;
    });
    widget.onChanged(HSVColor.fromAHSV(1, hue, sat, 1).toColor());
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final size = math.min(box.maxWidth, box.maxHeight);
        final color = HSVColor.fromAHSV(1, _hue, _sat, 1).toColor();
        return Semantics(
          label: 'Color wheel',
          value: 'Hue ${_hue.round()} degrees, saturation ${(_sat * 100).round()} percent',
          child: GestureDetector(
            onPanDown: (d) {
              _dragging = true;
              _handle(d.localPosition, size);
            },
            onPanUpdate: (d) => _handle(d.localPosition, size),
            onPanEnd: (_) {
              _dragging = false;
              widget.onChangeEnd?.call();
            },
            onPanCancel: () => _dragging = false,
            child: SizedBox.square(
              dimension: size,
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: RepaintBoundary(child: CustomPaint(painter: _WheelPainter())),
                  ),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _ThumbPainter(hue: _hue, sat: _sat, color: color, active: _dragging),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WheelPainter extends CustomPainter {
  const _WheelPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final center = Offset(r, r);
    final rect = Rect.fromCircle(center: center, radius: r);

    final hues = [for (var h = 0; h <= 360; h += 30) HSVColor.fromAHSV(1, h % 360.0, 1, 1).toColor()];
    canvas.drawCircle(center, r, Paint()..shader = SweepGradient(colors: hues).createShader(rect));
    canvas.drawCircle(
      center,
      r,
      Paint()..shader = const RadialGradient(colors: [Colors.white, Color(0x00FFFFFF)]).createShader(rect),
    );
    // Subtle rim so the wheel edge reads on OLED black.
    canvas.drawCircle(
      center,
      r - 0.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = Colors.white.withValues(alpha: 0.08),
    );
  }

  @override
  bool shouldRepaint(_WheelPainter old) => false;
}

class _ThumbPainter extends CustomPainter {
  _ThumbPainter({required this.hue, required this.sat, required this.color, required this.active});

  final double hue;
  final double sat;
  final Color color;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final a = hue * math.pi / 180;
    final p = Offset(r + math.cos(a) * sat * r, r + math.sin(a) * sat * r);
    final thumbR = active ? 18.0 : 14.0;

    canvas.drawCircle(
      p,
      thumbR + 6,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawCircle(p, thumbR, Paint()..color = Colors.white);
    canvas.drawCircle(p, thumbR - 3.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ThumbPainter old) =>
      old.hue != hue || old.sat != sat || old.active != active || old.color != color;
}
