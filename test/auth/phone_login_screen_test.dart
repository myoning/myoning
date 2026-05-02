import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:myoning/screens/auth/phone_login_screen.dart';
import 'package:myoning/services/auth_service.dart';

class _StubAuthService extends AuthService {
  Object? requestResult;
  String? lastPhone;

  _StubAuthService({this.requestResult});

  @override
  Future<AuthState> build() async => const AuthState();

  @override
  Future<Object?> requestOtp(String phone) async {
    lastPhone = phone;
    return requestResult;
  }
}

GoRouter _router() {
  return GoRouter(
    initialLocation: '/login',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const Text('home')),
      GoRoute(path: '/login', builder: (_, _) => const PhoneLoginScreen()),
      GoRoute(
        path: '/login/verify',
        builder: (_, state) => Text('verify:${state.uri.queryParameters["phone"]}'),
      ),
    ],
  );
}

Widget _wrap(_StubAuthService stub) {
  return ProviderScope(
    overrides: [authServiceProvider.overrideWith(() => stub)],
    child: MaterialApp.router(routerConfig: _router()),
  );
}

void main() {
  testWidgets('shows the prompt and the +56 prefix', (tester) async {
    await tester.pumpWidget(_wrap(_StubAuthService()));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tu número de WhatsApp'), findsOneWidget);
    expect(find.text('+56'), findsOneWidget);
  });

  testWidgets('on success goes to /login/verify with the phone', (tester) async {
    final stub = _StubAuthService(requestResult: null);
    await tester.pumpWidget(_wrap(stub));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '+56999990001');
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();

    expect(stub.lastPhone, '+56999990001');
    expect(find.text('verify:+56999990001'), findsOneWidget);
  });

  testWidgets('on rate-limit shows a friendly error', (tester) async {
    final stub = _StubAuthService(requestResult: 'rate_limited');
    await tester.pumpWidget(_wrap(stub));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '+56999990002');
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Espera 30 segundos'), findsOneWidget);
  });

  testWidgets('on invalid_phone shows a friendly error', (tester) async {
    final stub = _StubAuthService(requestResult: 'invalid_phone');
    await tester.pumpWidget(_wrap(stub));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '123');
    await tester.tap(find.text('Enviar código'));
    await tester.pumpAndSettle();

    expect(find.textContaining('código de país'), findsOneWidget);
  });
}
