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

  static TextStyle display(double size, {FontWeight weight = FontWeight.w700}) =>
      GoogleFonts.spaceGrotesk(
        fontSize: size,
        fontWeight: weight,
        color: Palette.text,
        height: 1.1,
        letterSpacing: -0.4,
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
        headlineLarge: display(32),
        headlineMedium: display(26),
        headlineSmall: display(22),
        titleLarge: display(20),
        titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        bodyMedium: text.bodyMedium?.copyWith(
          color: Palette.textSoft,
          height: 1.45,
        ),
        bodySmall: text.bodySmall?.copyWith(color: Palette.textMuted),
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
        contentTextStyle: text.bodyMedium?.copyWith(
          color: Palette.black,
          fontWeight: FontWeight.w600,
        ),
        actionTextColor: Palette.black,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: Palette.text,
          minimumSize: const Size.fromHeight(48),
          side: const BorderSide(color: Palette.outlineStrong),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: Palette.text,
          minimumSize: const Size(48, 48),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: Palette.accent,
        linearTrackColor: Color(0x38FFFFFF),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: Palette.accent,
        thumbColor: Palette.accent,
        inactiveTrackColor: Palette.outline,
      ),
    );
  }
}
