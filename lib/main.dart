import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'router/app_router.dart';
import 'theme/colors.dart';
import 'theme/mo_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Drop the leading `#/` from web URLs so myoning.com/vero stays
  // myoning.com/vero instead of myoning.com/vero#/vero.
  usePathUrlStrategy();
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
    );
  }
}
