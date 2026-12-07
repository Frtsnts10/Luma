import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:led_dmx_controller/app.dart';
import 'package:led_dmx_controller/core/ble/led_protocol.dart';
import 'package:led_dmx_controller/core/ble/mock_ble_service.dart';
import 'package:led_dmx_controller/features/controller/widgets/color_wheel.dart';
import 'package:led_dmx_controller/features/shared/power_toggle.dart';
import 'package:led_dmx_controller/providers/ble_providers.dart';
import 'package:led_dmx_controller/providers/device_list_provider.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late MockBleService ble;

  Future<ProviderContainer> pumpApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    ble = MockBleService(connectDelay: const Duration(milliseconds: 10), logWrites: false);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs), bleServiceProvider.overrideWithValue(ble)],
        child: const LedDmxApp(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50)); // auto-connect
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(LedDmxApp)));
  }

  List<String> framesFor(String id) => [
    for (final w in ble.writes)
      if (w.deviceId == id) hexFrame(w.bytes),
  ];

  testWidgets('Hub shows seeded mock devices, auto-connected', (tester) async {
    final c = await pumpApp(tester);
    expect(find.text('Desk Strip'), findsOneWidget);
    expect(find.text('Ambient Car'), findsOneWidget);
    expect(find.text('BLE Connected'), findsOneWidget);
    expect(find.text('2 of 2 connected'), findsOneWidget);
    expect(find.text('MOCK'), findsOneWidget);
    expect(c.read(deviceListProvider).every((d) => d.isConnected), isTrue);
  });

  testWidgets('power toggle sends power-off frame to that device only', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byType(PowerToggle).first);
    await tester.pumpAndSettle();
    expect(framesFor(MockBleService.deskStripId), ['7E 00 04 00 00 00 FF 00 EF']);
    expect(framesFor(MockBleService.ambientCarId), isEmpty);
  });

  testWidgets('controller: wheel drag is throttled, modes tab sends mode frame', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Desk Strip'));
    await tester.pumpAndSettle();
    expect(find.text('Color'), findsOneWidget);
    expect(find.text('Modes'), findsOneWidget);

    // Drag across the wheel for ~300ms in 30 small steps (10ms each).
    final wheel = tester.getCenter(find.byType(ColorWheel));
    final g = await tester.startGesture(wheel + const Offset(10, 0));
    for (var i = 0; i < 30; i++) {
      await g.moveBy(const Offset(3, 2));
      await tester.pump(const Duration(milliseconds: 10));
    }
    await g.up();
    await tester.pump(const Duration(milliseconds: 200));

    final colorFrames = framesFor(MockBleService.deskStripId).where((f) => f.startsWith('7E 00 05 03'));
    expect(colorFrames, isNotEmpty);
    expect(colorFrames.length, lessThanOrEqualTo(9), reason: '30 inputs over ~300ms @50ms throttle');

    await tester.tap(find.text('Modes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ocean Wave'));
    await tester.pumpAndSettle();
    expect(framesFor(MockBleService.deskStripId), contains('7E 00 03 84 03 00 00 00 EF'));
  });

  testWidgets('All Off preset powers off every device', (tester) async {
    final c = await pumpApp(tester);
    await tester.drag(find.text('Warm Relax'), const Offset(-800, 0)); // scroll the chip bar
    await tester.pumpAndSettle();
    await tester.tap(find.text('All Off'));
    await tester.pumpAndSettle();
    expect(c.read(deviceListProvider).every((d) => !d.isOn), isTrue);
    expect(framesFor(MockBleService.ambientCarId), ['7E 00 04 00 00 00 FF 00 EF']);
    await tester.pump(const Duration(seconds: 2)); // let snackbar timer finish
  });

  testWidgets('scan sheet finds LED devices and adds one', (tester) async {
    final c = await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.pump(); // build the sheet → starts the scan
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100)); // let mock results trickle in
    }
    expect(find.text('ELK-BLEDOM'), findsOneWidget);
    expect(find.text('Galaxy Buds Pro'), findsNothing, reason: 'non-LED hidden by default');
    await tester.tap(find.text('ELK-BLEDOM'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(c.read(deviceListProvider).length, 3);
    await tester.pump(const Duration(seconds: 13)); // scan timeout timer
  });
}
