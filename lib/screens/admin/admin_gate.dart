import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../services/auth_service.dart';
import '../../theme/colors.dart';
import 'admin_shell.dart';
import 'desktop/desktop_admin_shell.dart';

/// Gates the admin behind owner auth.
///
/// - Auth loading → a brief spinner.
/// - Not authenticated → bounce to `/login` (the admin is owner-only).
/// - Authenticated → the responsive admin: desktop shell ≥1100px, else the
///   mobile shell.
class AdminGate extends ConsumerWidget {
  const AdminGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authServiceProvider);

    return auth.when(
      loading: () => const _GateSpinner(),
      error: (_, _) => _bounceToLogin(context),
      data: (state) {
        if (!state.isAuthenticated) return _bounceToLogin(context);
        return LayoutBuilder(
          builder: (ctx, constraints) => constraints.maxWidth >= 1100
              ? const DesktopAdminShell()
              : const AdminShell(),
        );
      },
    );
  }

  Widget _bounceToLogin(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) context.go('/login');
    });
    return const _GateSpinner();
  }
}

class _GateSpinner extends StatelessWidget {
  const _GateSpinner();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: MoColors.cream,
      body: Center(child: CircularProgressIndicator(color: MoColors.caramel)),
    );
  }
}
