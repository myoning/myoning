import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../data/models/product.dart';
import '../data/models/store.dart';
import '../screens/admin/admin_gate.dart';
import '../screens/auth/otp_verify_screen.dart';
import '../screens/auth/phone_login_screen.dart';
import '../screens/buyer/empty_store.dart';
import '../screens/buyer/product_detail_screen.dart';
import '../screens/buyer/storefront_screen.dart';
import '../screens/directory/directory_map_screen.dart';
import '../screens/directory/directory_screen.dart';
import '../screens/onboarding/onboarding_screen.dart';
import '../screens/onboarding/splash_screen.dart';
import '../util/nav_trace.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  observers: <NavigatorObserver>[NavTraceObserver()],
  errorBuilder: (ctx, state) =>
      Scaffold(body: EmptyStore.notFound(slug: state.uri.toString())),
  routes: [
    GoRoute(path: '/', builder: (_, _) => const SplashScreen()),
    GoRoute(path: '/login', builder: (_, _) => const PhoneLoginScreen()),
    GoRoute(
      path: '/login/verify',
      builder: (_, state) =>
          OtpVerifyScreen(phone: state.uri.queryParameters['phone'] ?? ''),
    ),
    GoRoute(
      path: '/onboarding/:step',
      builder: (_, state) => OnboardingScreen(
        step: int.tryParse(state.pathParameters['step'] ?? '1') ?? 1,
      ),
    ),
    GoRoute(path: '/admin', builder: (_, _) => const AdminGate()),
    GoRoute(path: '/tiendas', builder: (_, _) => const DirectoryScreen()),
    GoRoute(
      path: '/tiendas/mapa',
      builder: (_, _) => const DirectoryMapScreen(),
    ),
    GoRoute(
      path: '/:slug',
      builder: (_, state) =>
          StorefrontScreen(slug: state.pathParameters['slug']!),
      routes: [
        // Product detail is a pushed sub-route so the browser/edge-swipe back
        // closes it and returns to the storefront (instead of desyncing the
        // URL the way an imperative Navigator.push did).
        GoRoute(
          path: 'p/:pid',
          builder: (_, state) {
            final args = state.extra;
            if (args is (Store, Product)) {
              return ProductDetailScreen(store: args.$1, product: args.$2);
            }
            // No args (deep link / hard refresh lost `extra`) — fall back to
            // the storefront rather than crashing.
            return StorefrontScreen(slug: state.pathParameters['slug']!);
          },
        ),
      ],
    ),
  ],
);
