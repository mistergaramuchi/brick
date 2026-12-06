import 'package:flutter/material.dart';

class BrickColors {
  static const background = Color(0xFFF7F7F4);
  static const warmGray = Color(0xFFECEBE7);
  static const surface = Color(0xFFFFFFFF);
  static const charcoal = Color(0xFF1F2328);
  static const muted = Color(0xFF6E7378);
  static const sage = Color(0xFF6F8B62);
  static const softSage = Color(0xFFEEF3EC);
  static const softBlue = Color(0xFF7FA6C9);
  static const border = Color(0xFFE6E2DC);
  static const danger = Color(0xFFB34A42);
}

class BrickTheme {
  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: BrickColors.sage,
      brightness: Brightness.light,
      primary: BrickColors.sage,
      secondary: BrickColors.softBlue,
      surface: BrickColors.surface,
      error: BrickColors.danger,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: BrickColors.background,
      canvasColor: BrickColors.background,
      fontFamily: 'Inter',
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _BrickSlidePageTransitionsBuilder(),
          TargetPlatform.iOS: _BrickSlidePageTransitionsBuilder(),
          TargetPlatform.macOS: _BrickSlidePageTransitionsBuilder(),
          TargetPlatform.linux: _BrickSlidePageTransitionsBuilder(),
          TargetPlatform.windows: _BrickSlidePageTransitionsBuilder(),
          TargetPlatform.fuchsia: _BrickSlidePageTransitionsBuilder(),
        },
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 42,
          height: 1.06,
          fontWeight: FontWeight.w600,
          color: BrickColors.charcoal,
        ),
        headlineLarge: TextStyle(
          fontSize: 30,
          height: 1.12,
          fontWeight: FontWeight.w600,
          color: BrickColors.charcoal,
        ),
        headlineMedium: TextStyle(
          fontSize: 24,
          height: 1.18,
          fontWeight: FontWeight.w600,
          color: BrickColors.charcoal,
        ),
        titleLarge: TextStyle(
          fontSize: 21,
          height: 1.2,
          fontWeight: FontWeight.w600,
          color: BrickColors.charcoal,
        ),
        titleMedium: TextStyle(
          fontSize: 17,
          height: 1.25,
          fontWeight: FontWeight.w700,
          color: BrickColors.charcoal,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          height: 1.45,
          fontWeight: FontWeight.w400,
          color: BrickColors.charcoal,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          height: 1.42,
          fontWeight: FontWeight.w400,
          color: BrickColors.muted,
        ),
        labelLarge: TextStyle(
          fontSize: 15,
          height: 1.2,
          fontWeight: FontWeight.w600,
          color: BrickColors.charcoal,
        ),
        labelMedium: TextStyle(
          fontSize: 12,
          height: 1.2,
          fontWeight: FontWeight.w600,
          letterSpacing: 0,
          color: BrickColors.muted,
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: BrickColors.background,
        foregroundColor: BrickColors.charcoal,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: BrickColors.charcoal,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: BrickColors.surface,
        elevation: 0,
        selectedItemColor: BrickColors.sage,
        unselectedItemColor: BrickColors.muted,
        type: BottomNavigationBarType.fixed,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.fixed,
        backgroundColor: BrickColors.charcoal.withValues(alpha: .5),
        contentTextStyle: const TextStyle(
          color: BrickColors.surface,
          fontSize: 14,
          height: 1.3,
          fontWeight: FontWeight.w600,
        ),
        actionTextColor: BrickColors.surface,
        disabledActionTextColor: BrickColors.surface.withValues(alpha: .55),
        elevation: 0,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
        dismissDirection: DismissDirection.down,
      ),
      dividerTheme: const DividerThemeData(
        color: BrickColors.border,
        thickness: 1,
        space: 1,
      ),
    );
  }
}

class _BrickSlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const _BrickSlidePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(1, 0),
        end: Offset.zero,
      ).animate(curved),
      child: child,
    );
  }
}
