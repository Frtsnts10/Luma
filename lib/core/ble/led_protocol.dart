import '../../models/rgb_pin_order.dart';

/// Hardware byte encoding, decoupled from BLE transport (CLAUDE.md rule #1).
///
/// Swap the implementation once real frames are captured via HCI snoop log;
/// nothing else in the app needs to change.
abstract interface class LedProtocolAdapter {
  /// Candidate (service, writeCharacteristic) UUID pairs, tried in order.
  List<({String service, String characteristic})> get uuidCandidates;

  List<int> powerOn();
  List<int> powerOff();
  List<int> color(int r, int g, int b, RgbPinOrder order);

  /// [percent] 0–100.
  List<int> brightness(int percent);
  List<int> mode(int modeId);

  /// [percent] 0–100.
  List<int> speed(int percent);
}

/// Default 9-byte `7E … EF` frame family (ELK-BLEDOM / LotusLantern / LED DMX).
///
/// STATUS: PLACEHOLDER — see docs/ble-protocol.md §3 before trusting these.
class LedProtocol implements LedProtocolAdapter {
  const LedProtocol();

  static String _uuid16(String short) => '0000$short-0000-1000-8000-00805f9b34fb';

  static final List<String> knownServiceUuids = [_uuid16('fff0'), _uuid16('ffe0'), _uuid16('ae00')];

  @override
  List<({String service, String characteristic})> get uuidCandidates => [
    (service: _uuid16('fff0'), characteristic: _uuid16('fff3')),
    (service: _uuid16('ffe0'), characteristic: _uuid16('ffe1')),
    (service: _uuid16('ae00'), characteristic: _uuid16('ae01')),
  ];

  static List<int> _frame(int b1, int b2, int b3, int b4, int b5, int b6, int b7) => [
    0x7E,
    b1,
    b2,
    b3,
    b4,
    b5,
    b6,
    b7,
    0xEF,
  ];

  static int _byte(int v) => v.clamp(0, 255);
  static int _pct(int v) => v.clamp(0, 100);

  @override
  List<int> powerOn() => _frame(0x00, 0x04, 0xF0, 0x00, 0x01, 0xFF, 0x00);

  @override
  List<int> powerOff() => _frame(0x00, 0x04, 0x00, 0x00, 0x00, 0xFF, 0x00);

  @override
  List<int> color(int r, int g, int b, RgbPinOrder order) {
    final c = order.remap(_byte(r), _byte(g), _byte(b));
    return _frame(0x00, 0x05, 0x03, c[0], c[1], c[2], 0x00);
  }

  @override
  List<int> brightness(int percent) => _frame(0x00, 0x01, _pct(percent), 0x00, 0x00, 0x00, 0x00);

  @override
  List<int> mode(int modeId) => _frame(0x00, 0x03, _byte(modeId), 0x03, 0x00, 0x00, 0x00);

  @override
  List<int> speed(int percent) => _frame(0x00, 0x02, _pct(percent), 0x00, 0x00, 0x00, 0x00);
}

String hexFrame(List<int> bytes) => bytes.map((b) => b.toRadixString(16).padLeft(2, '0').toUpperCase()).join(' ');
