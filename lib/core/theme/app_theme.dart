import 'package:flutter/material.dart';

/// Identité visuelle commune à tous les écrans.
ThemeData buildAppTheme() => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: const Color(0xFF49334D),
    brightness: Brightness.light,
  ),
  scaffoldBackgroundColor: const Color(0xFFF8F5FA),
  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xFFF8F5FA),
    centerTitle: false,
  ),
  inputDecorationTheme: const InputDecorationTheme(
    border: OutlineInputBorder(),
    filled: true,
    fillColor: Colors.white,
  ),
  snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
);
