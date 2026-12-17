import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'palette.dart';

abstract final class AppTheme {
  static const overlayStyle = SystemUiOverlayStyle(
    statusBarColor: Color(0x00000000),
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0x00000000),
    systemNavigationBarDividerColor: Color(0x00000000),
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: false,
    systemStatusBarContrastEnforced: false,
  );

  static TextStyle display(
    double size, {
    FontWeight weight = FontWeight.w700,
    double height = 1.1,
    double spacing = 0,
  }) => GoogleFonts.spaceGrotesk(
    fontSize: size,
    fontWeight: weight,
    color: Palette.text,
    height: height,
    letterSpacing: spacing,
  );

  static TextStyle ui(
    double size, {
    FontWeight weight = FontWeight.w400,
    Color color = Palette.text,
    double? height,
  }) => GoogleFonts.inter(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: 0,
  );

  static ThemeData build() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: Palette.black,
      colorScheme: const ColorScheme.dark(
        primary: Palette.accent,
        onPrimary: Palette.accentInk,
        secondary: Palette.accent,
        onSecondary: Palette.accentInk,
        surface: Palette.background,
        onSurface: Palette.text,
        surfaceContainerHighest: Palette.surfaceHigh,
        outline: Palette.outline,
        error: Palette.danger,
      ),
    );
    final text = GoogleFonts.interTextTheme(base.textTheme).apply(
      bodyColor: Palette.text,
      displayColor: Palette.text,
    );
    return base.copyWith(
      textTheme: text.copyWith(
        headlineLarge: display(32, spacing: -0.64),
        headlineMedium: display(28, spacing: -0.28),
        headlineSmall: display(24),
        titleLarge: display(20),
        titleMedium: ui(18, weight: FontWeight.w700),
        titleSmall: ui(15, weight: FontWeight.w600, height: 1.25),
        bodyLarge: ui(15, height: 1.5),
        bodyMedium: ui(14, color: Palette.textSoft, height: 1.5),
        bodySmall: ui(13, color: Palette.textMuted, height: 1.4),
        labelLarge: ui(15, weight: FontWeight.w700),
        labelMedium: ui(14, weight: FontWeight.w600),
        labelSmall: ui(12),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Palette.black,
        foregroundColor: Palette.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: overlayStyle,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      splashFactory: InkSparkle.splashFactory,
      dividerTheme: const DividerThemeData(
        color: Palette.surfaceRaised,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Palette.chipLight,
        contentTextStyle: ui(14, weight: FontWeight.w500, color: Palette.black),
        actionTextColor: Palette.accentDeep,
        insetPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Palette.background,
        modalBackgroundColor: Palette.background,
        showDragHandle: true,
        dragHandleColor: Palette.outlineStrong,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Palette.surface,
        labelStyle: const TextStyle(color: Palette.textMuted),
        hintStyle: const TextStyle(color: Palette.textFaint),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: Palette.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: Palette.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: Palette.text, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(6),
          borderSide: const BorderSide(color: Palette.danger),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: Palette.text,
          foregroundColor: Palette.black,
          disabledBackgroundColor: Palette.surfaceHigh,
          disabledForegroundColor: Palette.textFaint,
          minimumSize: const Size.fromHeight(48),
          iconSize: 20,
          textStyle: ui(15, weight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: Palette.text,
          backgroundColor: Palette.surfaceHigh,
          minimumSize: const Size.fromHeight(48),
          iconSize: 20,
          side: BorderSide.none,
          textStyle: ui(15, weight: FontWeight.w700),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: Palette.text,
          minimumSize: const Size(48, 44),
          textStyle: ui(14, weight: FontWeight.w600),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: Palette.accent,
        linearTrackColor: Palette.track,
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: Palette.accent,
        thumbColor: Palette.accent,
        inactiveTrackColor: Palette.outline,
        trackHeight: 4,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? Palette.accentInk : Palette.textMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? Palette.accent : Palette.surfaceHigh,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Color(0x00000000)),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
        horizontalTitleGap: 14,
        minTileHeight: 60,
        iconColor: Palette.text,
        titleTextStyle: ui(15, weight: FontWeight.w600),
        subtitleTextStyle: ui(13, color: Palette.textMuted),
      ),
    );
  }
}
