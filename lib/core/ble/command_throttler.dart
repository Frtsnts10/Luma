import 'dart:async';
import 'dart:collection';

import 'package:material_ui/material_ui.dart' show debugPrint;

/// Per-device write queue that keeps BLE buffers from locking up.
///
/// * Continuous inputs (colour wheel, sliders) are pushed with a [key]; only the
///   latest frame per key survives, and at most one frame leaves every
///   [interval] (default 50ms, within the 40–60ms window in CLAUDE.md).
/// * Discrete commands ([sendNow]) skip the wait, cancel any stale pending
///   frame with the same key, and are still serialized with everything else.
class CommandThrottler {
  CommandThrottler({required this.sink, this.interval = const Duration(milliseconds: 50)});

  final Future<void> Function(List<int> bytes) sink;
  final Duration interval;

  final LinkedHashMap<String, List<int>> _pending = LinkedHashMap();

  /// Non-null while the [interval] window after the last write is open.
  Timer? _cooldown;
  Future<void> _chain = Future.value();
  bool _disposed = false;

  /// Queue the latest frame for [key]; older pending frames for it are dropped.
  /// Sent immediately if the line is idle (leading edge), otherwise when the
  /// current cooldown window closes (trailing edge — the final value always
  /// goes out).
  void push(String key, List<int> bytes) {
    if (_disposed) return;
    _pending.remove(key); // re-insert at the back so keys rotate fairly
    _pending[key] = bytes;
    if (_cooldown == null) _sendNext();
  }

  /// Send immediately (power, mode selection, presets).
  Future<void> sendNow(String key, List<int> bytes) {
    if (_disposed) return Future.value();
    _pending.remove(key);
    _cooldown ??= Timer(interval, _onCooldownEnd);
    return _write(bytes);
  }

  void _sendNext() {
    if (_disposed || _pending.isEmpty) return;
    final key = _pending.keys.first;
    _write(_pending.remove(key)!);
    _cooldown = Timer(interval, _onCooldownEnd);
  }

  void _onCooldownEnd() {
    _cooldown = null;
    _sendNext();
  }

  Future<void> _write(List<int> bytes) {
    return _chain = _chain.then((_) => sink(bytes)).catchError((Object e) {
      debugPrint('BLE write failed: $e');
    });
  }

  void dispose() {
    _disposed = true;
    _cooldown?.cancel();
    _pending.clear();
  }
}
