import 'package:flutter/material.dart';

const agroInk = Color(0xff102d26);
const agroGreen = Color(0xff16624a);
const agroMuted = Color(0xff52655e);
const agroCanvas = Color(0xfff5f7f2);
const agroOutline = Color(0xffe1e8df);

ThemeData agroTheme() {
  final colors = ColorScheme.fromSeed(
    seedColor: agroGreen,
    primary: agroGreen,
    onSurface: agroInk,
    surface: Colors.white,
    surfaceTint: Colors.transparent,
    outlineVariant: agroOutline,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: colors);
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: const BorderSide(color: agroOutline),
  );

  return base.copyWith(
    scaffoldBackgroundColor: agroCanvas,
    textTheme: base.textTheme.copyWith(
      headlineMedium: const TextStyle(
        color: agroInk,
        fontSize: 30,
        fontWeight: FontWeight.w800,
        height: 1.13,
        letterSpacing: -.8,
      ),
      titleLarge: const TextStyle(
        color: agroInk,
        fontSize: 22,
        fontWeight: FontWeight.w700,
        height: 1.2,
        letterSpacing: -.35,
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: agroCanvas,
      foregroundColor: agroInk,
      scrolledUnderElevation: 0,
      titleSpacing: 16,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      backgroundColor: Colors.white,
      elevation: 0,
      indicatorColor: const Color(0xffdbeee3),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          color: states.contains(WidgetState.selected) ? agroInk : agroMuted,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: Colors.white,
      border: border,
      enabledBorder: border,
      focusedBorder: border.copyWith(
        borderSide: const BorderSide(color: agroGreen, width: 2),
      ),
      errorMaxLines: 3,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: agroGreen,
        side: const BorderSide(color: Color(0xffcddbd2)),
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      selectedColor: const Color(0xffdbeee3),
      backgroundColor: Colors.white,
      side: const BorderSide(color: agroOutline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
