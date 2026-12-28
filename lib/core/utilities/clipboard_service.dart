import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';

import '../storage/secure_storage_service.dart';

class ClipboardService {
  static Timer? _timer;
  static String? _owned;
  static int _generation = 0;

  static Future<void> copyWithAutoClear(
    String text, {
    int timeoutSeconds = 30,
  }) async {
    final generation = ++_generation;
    if (Platform.isAndroid || Platform.isWindows) {
      await DeviceAccess.channel.invokeMethod<void>('copy', text);
    } else {
      await Clipboard.setData(ClipboardData(text: text));
    }
    if (generation != _generation) {
      if (_owned == null) await _erase(text);
      return;
    }
    _timer?.cancel();
    _owned = text;
    _timer = Timer(Duration(seconds: timeoutSeconds), clear);
  }

  static Future<void> clear() async {
    ++_generation;
    _timer?.cancel();
    final value = _owned;
    _owned = null;
    if (value != null) await _erase(value);
  }

  static Future<void> _erase(String value) async {
    try {
      if (Platform.isWindows) {
        await DeviceAccess.channel.invokeMethod<void>('clear');
        return;
      }
      if ((await Clipboard.getData(Clipboard.kTextPlain))?.text == value) {
        await Clipboard.setData(const ClipboardData(text: ''));
      }
    } catch (_) {
      /* Clipboard access can be denied in the background. */
    }
  }
}
