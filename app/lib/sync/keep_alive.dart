import 'dart:io';

import 'package:flutter/services.dart';

/// Android: keeps the main device answering Wi-Fi sync while Rieki is in the
/// background (android SyncKeepAliveService — a notification says so).
/// Nothing on other systems: a computer keeps serving while Rieki is open.
class KeepAlive {
  static const _channel = MethodChannel('rieki/keep_alive');
  static bool? _on;

  static Future<void> set(bool on, {String business = ''}) async {
    if (!Platform.isAndroid || _on == on) return;
    _on = on;
    try {
      await _channel.invokeMethod<bool>(on ? 'start' : 'stop', {'business': business});
    } catch (_) {
      _on = null; // try again next time
    }
  }
}
