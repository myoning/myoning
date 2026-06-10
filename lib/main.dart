import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';

import 'router/app_router.dart';
import 'theme/colors.dart';
import 'theme/mo_theme.dart';
import 'util/nav_trace.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Drop the leading `#/` from web URLs so myoning.com/vero stays
  // myoning.com/vero instead of myoning.com/vero#/vero.
  usePathUrlStrategy();
  // Make imperative pushes reflect in the URL + browser history. Without this,
  // `context.push` doesn't update the URL on web and browser back/forward
  // desyncs; with it, go_router restores the pushed stack on popstate, so a
  // browser-back is a real pop of the pushed page (preserved, not rebuilt).
  GoRouter.optionURLReflectsImperativeAPIs = true;
  // TEMP: trace every location go_router commits, to diagnose the
  // back/forward-swipe desync. A bounce shows as A -> B -> A in quick
  // succession. Remove with nav_trace.dart once fixed.
  if (NavTrace.enabled) {
    appRouter.routerDelegate.addListener(() {
      final cfg = appRouter.routerDelegate.currentConfiguration;
      NavTrace.log('LOC  ${cfg.uri}   pages=${cfg.matches.length}');
    });
  }
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: MoColors.cream,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const ProviderScope(child: MyoningApp()));
}

class MyoningApp extends StatelessWidget {
  const MyoningApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'myoning',
      debugShowCheckedModeBanner: false,
      theme: MoTheme.light(),
      routerConfig: appRouter,
      builder: (context, child) =>
          NavTraceOverlay(child: child ?? const SizedBox.shrink()),
    );
  }
}
