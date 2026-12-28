import 'package:flutter/material.dart';

const ink = Color(0xff162f30),
    pine = Color(0xff006555),
    paper = Color(0xfff6f6f0),
    muted = Color(0xff526663),
    brass = Color(0xff94600b),
    mint = Color(0xffd6eee5),
    rule = Color(0xffd5ded8),
    danger = Color(0xffa03229);
const heading = TextStyle(
  fontSize: 25,
  fontWeight: FontWeight.w700,
  color: ink,
  letterSpacing: -.65,
);
const caption = TextStyle(
  color: muted,
  fontWeight: FontWeight.w500,
  fontSize: 13,
);
const eyebrow = TextStyle(
  color: pine,
  fontWeight: FontWeight.w700,
  fontSize: 12,
  letterSpacing: 1.4,
);
const shape = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(9)),
);
ThemeData vaultTheme() {
  final colors = ColorScheme.fromSeed(seedColor: pine).copyWith(
    primary: pine,
    onPrimary: Colors.white,
    secondary: pine,
    secondaryContainer: mint,
    onSecondaryContainer: ink,
    surface: Colors.white,
    onSurface: ink,
    onSurfaceVariant: muted,
    error: danger,
    outlineVariant: rule,
  );
  const edge = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(9)),
    borderSide: BorderSide(color: Color(0xff95a7a0)),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    scaffoldBackgroundColor: paper,
    focusColor: pine.withValues(alpha: .18),
    appBarTheme: const AppBarTheme(
      backgroundColor: paper,
      foregroundColor: ink,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'Roboto',
        fontSize: 19,
        fontWeight: FontWeight.bold,
        color: ink,
      ),
    ),
    dividerTheme: const DividerThemeData(color: rule, space: 1),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: ink,
      behavior: SnackBarBehavior.floating,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: shape,
        minimumSize: const Size(48, 48),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: shape,
        minimumSize: const Size(48, 48),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: edge,
      enabledBorder: edge,
      focusedBorder: edge.copyWith(
        borderSide: const BorderSide(color: pine, width: 2),
      ),
      errorMaxLines: 3,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 16),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: mint,
      height: 70,
    ),
  );
}
