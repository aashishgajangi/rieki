import 'dart:io';

import 'package:flutter/services.dart';

/// Android: keeps the main device answering Wi-Fi sync while Rieki is in the
/// background (android SyncKeepAliveService — a notification says so).
/// Nothing on other systems: a computer keeps serving while Rieki is open.
class SyncKeepAlive {
  static const _channel = MethodChannel('rieki/keep_alive');
  static String? _last;

  /// [devices]: the other devices' names for the notification
  /// ("Computer and Pixel 6a can sync with this phone").
  static Future<void> set(bool on, {String business = '', List<String> devices = const []}) async {
    final shown = devices.length < 2
        ? devices.join()
        : '${devices.sublist(0, devices.length - 1).join(', ')} and ${devices.last}';
    final key = on ? 'on|$business|$shown' : 'off';
    if (!Platform.isAndroid || _last == key) return;
    _last = key;
    try {
      await _channel.invokeMethod<bool>(on ? 'start' : 'stop', {'business': business, 'devices': shown});
    } catch (_) {
      _last = null; // try again next time
    }
  }

  /// This phone's model ("Pixel 6a"), for its default device name; null
  /// elsewhere or before [loadModel].
  static String? model;

  static Future<void> loadModel() async {
    if (!Platform.isAndroid) return;
    try {
      model = await _channel.invokeMethod<String>('model');
    } catch (_) {}
  }
}
