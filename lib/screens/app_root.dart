import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import 'auth/login_screen.dart';
import 'auth/onboarding_screen.dart';
import 'auth/splash_screen.dart';
import 'company/company_shell.dart';
import 'student/student_shell.dart';

enum _Phase { splash, onboarding, app }

/// Splash -> onboarding (first launch only) -> role-based home.
class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  _Phase _phase = _Phase.splash;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<AuthProvider>().restoreSession();
    });
  }

  @override
  Widget build(BuildContext context) {
    switch (_phase) {
      case _Phase.splash:
        return SplashScreen(
          onDone: () => setState(() => _phase = _Phase.onboarding),
        );
      case _Phase.onboarding:
        return OnboardingScreen(
          onDone: () => setState(() => _phase = _Phase.app),
        );
      case _Phase.app:
        return const _AuthGate();
    }
  }
}

/// Shows the screen set that matches the signed-in user's role.
class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.restoring) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (!auth.isSignedIn) return const LoginScreen();
    return auth.isStudent ? const StudentShell() : const CompanyShell();
  }
}
