import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/loading_view.dart';
import '../main_shell.dart';
import 'login_screen.dart';

/// Shows the app when signed in, otherwise the login screen.
/// Firebase remembers the session, so users stay signed in.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.isInitializing) return const Scaffold(body: LoadingView());
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      child: auth.isLoggedIn ? const MainShell(key: ValueKey('app')) : const LoginScreen(),
    );
  }
}
