import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Colour temperature (Kelvin) → RGB, Tanner Helland approximation.
/// Good enough for RGB strips without a dedicated white channel.
Color kelvinToColor(double kelvin) {
  final t = kelvin.clamp(1000, 40000) / 100;
  double r, g, b;

  if (t <= 66) {
    r = 255;
    g = 99.4708025861 * math.log(t) - 161.1195681661;
  } else {
    r = 329.698727446 * math.pow(t - 60, -0.1332047592);
    g = 288.1221695283 * math.pow(t - 60, -0.0755148492);
  }

  if (t >= 66) {
    b = 255;
  } else if (t <= 19) {
    b = 0;
  } else {
    b = 138.5177312231 * math.log(t - 10) - 305.0447927307;
  }

  int c(double v) => v.round().clamp(0, 255);
  return Color.fromARGB(255, c(r), c(g), c(b));
}

const kCctMin = 2700.0;
const kCctMax = 6500.0;

String colorToHex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}';
