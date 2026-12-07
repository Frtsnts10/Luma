import 'package:flutter_test/flutter_test.dart';
import 'package:led_dmx_controller/core/ble/led_protocol.dart';
import 'package:led_dmx_controller/models/rgb_pin_order.dart';

void main() {
  const p = LedProtocol();

  test('frames match docs/ble-protocol.md placeholders', () {
    expect(hexFrame(p.powerOn()), '7E 00 04 F0 00 01 FF 00 EF');
    expect(hexFrame(p.powerOff()), '7E 00 04 00 00 00 FF 00 EF');
    expect(hexFrame(p.color(0xFF, 0x10, 0x01, RgbPinOrder.rgb)), '7E 00 05 03 FF 10 01 00 EF');
    expect(hexFrame(p.brightness(50)), '7E 00 01 32 00 00 00 00 EF');
    expect(hexFrame(p.mode(0x80)), '7E 00 03 80 03 00 00 00 EF');
    expect(hexFrame(p.speed(100)), '7E 00 02 64 00 00 00 00 EF');
  });

  test('every frame is 9 bytes', () {
    for (final f in [
      p.powerOn(),
      p.powerOff(),
      p.color(1, 2, 3, RgbPinOrder.bgr),
      p.brightness(1),
      p.mode(0x9C),
      p.speed(1),
    ]) {
      expect(f.length, 9);
      expect(f.first, 0x7E);
      expect(f.last, 0xEF);
    }
  });

  test('values are clamped', () {
    expect(p.brightness(250)[3], 100);
    expect(p.speed(-5)[3], 0);
    expect(p.color(300, -1, 0, RgbPinOrder.rgb).sublist(4, 7), [255, 0, 0]);
  });

  test('pin order remaps channels', () {
    const r = 0xAA, g = 0xBB, b = 0xCC;
    final expected = {
      RgbPinOrder.rgb: [r, g, b],
      RgbPinOrder.grb: [g, r, b],
      RgbPinOrder.brg: [b, r, g],
      RgbPinOrder.rbg: [r, b, g],
      RgbPinOrder.gbr: [g, b, r],
      RgbPinOrder.bgr: [b, g, r],
    };
    for (final e in expected.entries) {
      expect(p.color(r, g, b, e.key).sublist(4, 7), e.value, reason: e.key.label);
    }
  });
}
