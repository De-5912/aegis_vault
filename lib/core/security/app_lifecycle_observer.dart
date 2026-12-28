import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'auth_service.dart';

class AppLifecycleObserver extends StatefulWidget {
  const AppLifecycleObserver({
    super.key,
    required this.auth,
    required this.child,
  });
  final AuthService auth;
  final Widget child;
  @override
  State<AppLifecycleObserver> createState() => _Lifecycle();
}

class _Lifecycle extends State<AppLifecycleObserver>
    with WidgetsBindingObserver {
  Timer? _timer;
  DateTime? _deadline;
  int minutes = 0;
  int epoch = -1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_key);
    _sync();
  }

  bool _key(KeyEvent event) {
    if (event is KeyDownEvent) {
      if (widget.auth.isUnlocked &&
          event.logicalKey == LogicalKeyboardKey.keyL &&
          HardwareKeyboard.instance.isControlPressed) {
        widget.auth.lockVault();
        return true;
      }
      _activity();
    }
    return false;
  }

  @override
  void didUpdateWidget(covariant AppLifecycleObserver oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (minutes != widget.auth.lockTimeoutMinutes ||
        epoch != widget.auth.epoch) {
      minutes = widget.auth.lockTimeoutMinutes;
      epoch = widget.auth.epoch;
      _timer?.cancel();
      _deadline = null;
      _activity();
    }
  }

  void _activity() {
    if (!widget.auth.isUnlocked) return;
    final now = DateTime.now();
    if (_deadline != null && !now.isBefore(_deadline!)) {
      widget.auth.lockVault();
      return;
    }
    final timeout = Duration(minutes: minutes);
    _deadline = now.add(timeout);
    _timer?.cancel();
    _timer = Timer(timeout, widget.auth.lockVault);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.paused) {
      widget.auth.lockVault();
    } else if (state == AppLifecycleState.resumed &&
        _deadline != null &&
        DateTime.now().isAfter(_deadline!)) {
      widget.auth.lockVault();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_key);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _activity(),
    onPointerSignal: (_) => _activity(),
    child: widget.child,
  );
}
