import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'colors.dart';
import 'spacing.dart';
import 'typography.dart';

/// A horizontal slide page transition with **no interactive back-gesture**.
///
/// On the web the browser owns the back/forward swipe. Flutter's default
/// Cupertino transition adds its *own* edge-swipe drag gesture, which competes
/// with the browser's — so we use this gesture-free slide instead. Combined
/// with proper `push`/`pop` navigation (so browser-back is a real pop, not a
/// stack rebuild), the entering page slides in from the right on push and back
/// out to the right on pop — correct direction both ways, no flash, no
/// competing gesture.
class _SlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const _SlidePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final Animation<Offset> position = animation.drive(
      Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
          .chain(CurveTween(curve: Curves.fastOutSlowIn)),
    );
    return SlideTransition(position: position, child: child);
  }
}

const PageTransitionsTheme _webPageTransitions = PageTransitionsTheme(
  builders: <TargetPlatform, PageTransitionsBuilder>{
    TargetPlatform.android: _SlidePageTransitionsBuilder(),
    TargetPlatform.iOS: _SlidePageTransitionsBuilder(),
    TargetPlatform.macOS: _SlidePageTransitionsBuilder(),
    TargetPlatform.windows: _SlidePageTransitionsBuilder(),
    TargetPlatform.linux: _SlidePageTransitionsBuilder(),
    TargetPlatform.fuchsia: _SlidePageTransitionsBuilder(),
  },
);

class MoTheme {
  static ThemeData light() {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: MoColors.cream,
      // Web: gesture-free slide transitions (see [_SlidePageTransitionsBuilder])
      // so the browser owns the back/forward swipe and nothing competes. Native
      // builds keep the platform defaults (with their own back-gesture).
      pageTransitionsTheme:
          kIsWeb ? _webPageTransitions : base.pageTransitionsTheme,
      colorScheme: ColorScheme.fromSeed(
        seedColor: MoColors.caramel,
        primary: MoColors.caramel,
        onPrimary: MoColors.white,
        surface: MoColors.cream,
        onSurface: MoColors.ink,
        error: MoColors.dangerInk,
      ),
      textTheme: TextTheme(
        displayLarge: MoType.display(26),
        displayMedium: MoType.display(22),
        displaySmall: MoType.display(19),
        titleLarge: MoType.display(17),
        titleMedium: MoType.ui(14, weight: FontWeight.w600),
        titleSmall: MoType.ui(13, weight: FontWeight.w600),
        bodyLarge: MoType.ui(14),
        bodyMedium: MoType.ui(13),
        bodySmall: MoType.ui(11),
        labelLarge: MoType.ui(13, weight: FontWeight.w600),
        labelMedium: MoType.ui(11, weight: FontWeight.w600),
        labelSmall: MoType.ui(9, weight: FontWeight.w700),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: MoColors.white,
        foregroundColor: MoColors.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: MoType.display(17, weight: FontWeight.w600).copyWith(
          color: MoColors.ink,
        ),
        toolbarHeight: 56,
        shape: const Border(
          bottom: BorderSide(color: MoColors.border),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: MoColors.caramel,
          foregroundColor: MoColors.white,
          disabledBackgroundColor: MoColors.creamSoft,
          disabledForegroundColor: MoColors.inkMuted,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(MoR.md),
          ),
          textStyle: MoType.ui(14, weight: FontWeight.w600),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: MoColors.ink,
          side: const BorderSide(color: MoColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(MoR.md),
          ),
          textStyle: MoType.ui(14, weight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: MoColors.caramelDark,
          textStyle: MoType.ui(13, weight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: MoColors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MoR.md),
          borderSide: const BorderSide(color: MoColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MoR.md),
          borderSide: const BorderSide(color: MoColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MoR.md),
          borderSide: const BorderSide(color: MoColors.caramel, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(MoR.md),
          borderSide: const BorderSide(color: MoColors.dangerInk),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: MoSp.x4,
          vertical: MoSp.x3,
        ),
        hintStyle: MoType.ui(13).copyWith(color: MoColors.inkMuted),
        labelStyle: MoType.ui(11).copyWith(color: MoColors.inkSoft),
      ),
      dividerTheme: const DividerThemeData(
        color: MoColors.border,
        thickness: 1,
        space: 0,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: MoColors.cream,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(MoR.xl),
          ),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: MoColors.white,
        selectedItemColor: MoColors.caramel,
        unselectedItemColor: MoColors.inkMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        showUnselectedLabels: true,
        selectedLabelStyle: TextStyle(fontSize: 9, fontWeight: FontWeight.w600),
        unselectedLabelStyle: TextStyle(fontSize: 9, fontWeight: FontWeight.w500),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStatePropertyAll(MoColors.white),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return MoColors.caramel;
          return MoColors.border;
        }),
      ),
    );
  }
}
