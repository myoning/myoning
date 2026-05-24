// E2E: the owner admin is gated. Navigating to /admin while unauthenticated
// must bounce the user to the login screen. We stub the auth service to report
// "not authenticated" deterministically (no SharedPreferences / no network),
// mirroring the existing auth test's approach.

import 'package:flutter_test/flutter_test.dart';

import 'package:myoning/router/app_router.dart';
import 'package:myoning/services/auth_service.dart';

import 'harness.dart';

/// Auth service that is always unauthenticated and never touches platform
/// channels (SharedPreferences) or the network (Dio).
class _UnauthedAuthService extends AuthService {
  @override
  Future<AuthState> build() async => const AuthState();
}

void main() {
  setUp(resetRouter);

  testWidgets('6 · /admin redirects to login when unauthenticated', (
    tester,
  ) async {
    useMobileSurface(tester);
    await pumpApp(
      tester,
      overrides: [
        authServiceProvider.overrideWith(() => _UnauthedAuthService()),
      ],
    );

    // Navigate into the gated admin route.
    appRouter.go('/admin');
    await tester.pumpAndSettle();

    // AdminGate bounced us to /login: the PhoneLoginScreen content is shown,
    // and we are no longer on /admin.
    expect(find.textContaining('Tu número de WhatsApp'), findsOneWidget);
    expect(find.text('Enviar código'), findsOneWidget);
    expect(appRouter.routerDelegate.currentConfiguration.uri.path, '/login');
  });
}
