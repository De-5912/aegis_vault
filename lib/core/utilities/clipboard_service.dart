import 'dart:async';
import 'package:flutter/services.dart';

class ClipboardService {
  static Timer? _clearTimer;

  static Future<void> copyWithAutoClear(String text, {int timeoutSeconds = 30, void Function()? onCleared}) async {
    await Clipboard.setData(ClipboardData(text: text));
    _clearTimer?.cancel();
    _clearTimer = Timer(Duration(seconds: timeoutSeconds), () async {
      final currentData = await Clipboard.getData(Clipboard.kTextPlain);
      if (currentData?.text == text) {
        await Clipboard.setData(const ClipboardData(text: ''));
        onCleared?.call();
      }
    });
  }

  static void cancelAutoClear() {
    _clearTimer?.cancel();
    _clearTimer = null;
  }
}
