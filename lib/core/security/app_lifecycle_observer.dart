import 'dart:async';
import 'package:flutter/material.dart';
import 'auth_service.dart';

class AppLifecycleObserver extends StatefulWidget {
  final Widget child;
  final AuthService authService;

  const AppLifecycleObserver({
    super.key,
    required this.child,
    required this.authService,
  });

  @override
  State<AppLifecycleObserver> createState() => _AppLifecycleObserverState();
}

class _AppLifecycleObserverState extends State<AppLifecycleObserver> with WidgetsBindingObserver {
  Timer? _inactivityTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _resetInactivityTimer();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inactivityTimer?.cancel();
    super.dispose();
  }

  void _resetInactivityTimer() {
    _inactivityTimer?.cancel();
    final timeoutMinutes = widget.authService.lockTimeoutMinutes;
    if (timeoutMinutes > 0 && widget.authService.isUnlocked) {
      _inactivityTimer = Timer(Duration(minutes: timeoutMinutes), () {
        if (widget.authService.isUnlocked) {
          widget.authService.lockVault();
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      if (widget.authService.isUnlocked) {
        widget.authService.lockVault();
      }
    } else if (state == AppLifecycleState.resumed) {
      _resetInactivityTimer();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _resetInactivityTimer(),
      onPointerMove: (_) => _resetInactivityTimer(),
      onPointerUp: (_) => _resetInactivityTimer(),
      child: widget.child,
    );
  }
}
