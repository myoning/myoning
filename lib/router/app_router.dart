import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../screens/admin/admin_gate.dart';
import '../screens/auth/otp_verify_screen.dart';
import '../screens/auth/phone_login_screen.dart';
import '../screens/buyer/empty_store.dart';
import '../screens/buyer/storefront_screen.dart';
import '../screens/directory/directory_map_screen.dart';
import '../screens/directory/directory_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/onboarding/splash_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  errorBuilder: (ctx, state) => Scaffold(
    body: EmptyStore.notFound(slug: state.uri.toString()),
  ),
  routes: [
    GoRoute(
      path: '/',
      builder: (_, _) => const SplashScreen(),
    ),
    GoRoute(
      path: '/login',
      builder: (_, _) => const PhoneLoginScreen(),
    ),
    GoRoute(
      path: '/login/verify',
      builder: (_, state) => OtpVerifyScreen(
        phone: state.uri.queryParameters['phone'] ?? '',
      ),
    ),
    GoRoute(
      path: '/onboarding/:step',
      builder: (_, state) => OnboardingScreen(
        step: int.tryParse(state.pathParameters['step'] ?? '1') ?? 1,
      ),
    ),
    GoRoute(
      path: '/admin',
      builder: (_, _) => const AdminGate(),
    ),
    GoRoute(
      path: '/tiendas',
      builder: (_, _) => const DirectoryScreen(),
    ),
    GoRoute(
      path: '/tiendas/mapa',
      builder: (_, _) => const DirectoryMapScreen(),
    ),
    GoRoute(
      path: '/:slug',
      builder: (_, state) =>
          StorefrontScreen(slug: state.pathParameters['slug']!),
    ),
  ],
);
