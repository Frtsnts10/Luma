import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:led_dmx_controller/core/ble/command_throttler.dart';

void main() {
  test('continuous pushes are coalesced to ≤1 write per 50ms, latest wins', () {
    fakeAsync((async) {
      final sent = <int>[];
      final t = CommandThrottler(sink: (b) async => sent.add(b.first));

      // Simulate a slider drag: 100 updates over 200ms (every 2ms).
      for (var i = 0; i < 100; i++) {
        t.push('brightness', [i]);
        async.elapse(const Duration(milliseconds: 2));
      }
      async.elapse(const Duration(milliseconds: 200));

      expect(sent.first, 0, reason: 'leading edge is sent immediately');
      expect(sent.last, 99, reason: 'final value is never dropped');
      expect(sent.length, lessThanOrEqualTo(6), reason: '200ms / 50ms + leading/trailing');
      t.dispose();
    });
  });

  test('different keys rotate fairly', () {
    fakeAsync((async) {
      final sent = <String>[];
      final t = CommandThrottler(sink: (b) async => sent.add(String.fromCharCode(b.first)));
      t.push('color', [0x63]); // c
      t.push('brightness', [0x62]); // b
      t.push('speed', [0x73]); // s
      async.elapse(const Duration(milliseconds: 300));
      expect(sent, ['c', 'b', 's']);
      t.dispose();
    });
  });

  test('sendNow cancels a stale pending frame with the same key', () {
    fakeAsync((async) {
      final sent = <int>[];
      final t = CommandThrottler(sink: (b) async => sent.add(b.first));
      t.push('mode', [1]);
      async.elapse(Duration.zero); // leading edge goes out
      t.push('mode', [2]); // pending, waiting for the 50ms window
      t.sendNow('mode', [3]); // supersedes it
      async.elapse(const Duration(milliseconds: 200));
      expect(sent, [1, 3]);
      t.dispose();
    });
  });

  test('a failing write does not break the queue', () {
    fakeAsync((async) {
      final sent = <int>[];
      final t = CommandThrottler(
        sink: (b) async {
          if (b.first == 1) throw StateError('boom');
          sent.add(b.first);
        },
      );
      t.sendNow('a', [1]);
      t.sendNow('b', [2]);
      async.elapse(const Duration(milliseconds: 100));
      expect(sent, [2]);
      t.dispose();
    });
  });
}
