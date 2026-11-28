import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/security/auth_service.dart';
import '../core/security/app_lifecycle_observer.dart';
import 'theme.dart';
import '../features/onboarding/welcome_screen.dart';
import '../features/authentication/unlock_screen.dart';
import '../features/dashboard/dashboard_screen.dart';

class AegisVaultApp extends StatelessWidget {
  const AegisVaultApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthService>(
          create: (_) => AuthService()..init(),
        ),
      ],
      child: Consumer<AuthService>(
        builder: (context, authService, _) {
          return MaterialApp(
            title: 'Aegis Vault',
            debugShowCheckedModeBanner: false,
            theme: AegisTheme.darkTheme(),
            darkTheme: AegisTheme.darkTheme(),
            themeMode: ThemeMode.dark,
            home: AppLifecycleObserver(
              authService: authService,
              child: _buildMainView(context, authService),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMainView(BuildContext context, AuthService authService) {
    if (!authService.isInitialized) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: AegisTheme.primaryCyan),
        ),
      );
    }

    if (!authService.isVaultCreated) {
      return const WelcomeScreen();
    }

    if (!authService.isUnlocked) {
      return const UnlockScreen();
    }

    return const DashboardScreen();
  }
}
