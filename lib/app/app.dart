import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/security/auth_service.dart';
import '../core/security/app_lifecycle_observer.dart';
import 'theme.dart';
import '../features/access.dart';
import '../features/dashboard/dashboard_screen.dart';

class AegisVaultApp extends StatelessWidget {
  const AegisVaultApp({super.key, this.service});
  final AuthService? service;
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider<AuthService>(
    create: (_) => service ?? (AuthService()..init()),
    child: Consumer<AuthService>(
      builder: (context, auth, _) => AppLifecycleObserver(
        auth: auth,
        // Dispose routes, overlays, focus, snackbars and text controllers as a unit.
        child: MaterialApp(
          key: ValueKey(auth.epoch),
          title: 'Aegis Vault',
          debugShowCheckedModeBanner: false,
          theme: vaultTheme(),
          home: !auth.isInitialized
              ? const Scaffold(body: Center(child: CircularProgressIndicator()))
              : auth.isUnlocked && auth.emergency == null
              ? const DashboardScreen()
              : const AccessScreen(),
        ),
      ),
    ),
  );
}
