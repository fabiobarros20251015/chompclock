import 'package:flutter/material.dart';

/// Paleta extraída do protótipo ChompClock em cinza e branco.
abstract final class AppColors {
  static const background = Color(0xFFF7F8F9);
  static const ink = Color(0xFF252A30);
  static const muted = Color(0xFF707781);
  static const primary = Color(0xFF525B66);
  static const soft = Color(0xFFEEF0F2);
  static const line = Color(0xFFE7E9EC);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: AppColors.primary,
    brightness: Brightness.light).copyWith(primary: AppColors.primary,
    onPrimary: Colors.white, secondary: AppColors.primary,
    surface: Colors.white, onSurface: AppColors.ink,
    surfaceContainerHighest: AppColors.soft, outline: AppColors.muted,
    outlineVariant: AppColors.line, error: AppColors.ink, onError: Colors.white);
  return ThemeData(
    useMaterial3: true, colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    // Não inclui ficheiros de fontes nem depende de downloads em tempo de execução.
    // Inter é usada se estiver disponível; caso contrário utiliza a fonte do sistema.
    fontFamily: 'Inter', fontFamilyFallback: const ['Roboto', 'Arial'],
    appBarTheme: const AppBarTheme(backgroundColor: Colors.white,
      foregroundColor: AppColors.ink, surfaceTintColor: Colors.transparent,
      centerTitle: false, elevation: 0,
      titleTextStyle: TextStyle(fontSize: 22, fontWeight: FontWeight.w700,
        color: AppColors.ink)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.ink)),
      labelStyle: const TextStyle(color: AppColors.muted),
    ),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      backgroundColor: AppColors.primary, foregroundColor: Colors.white,
      minimumSize: const Size(0, 50),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700))),
    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.primary, minimumSize: const Size(0, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)))),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white, indicatorColor: AppColors.soft,
      surfaceTintColor: Colors.transparent, height: 70),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.ink),
    dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1),
    textTheme: const TextTheme(
      headlineMedium: TextStyle(fontSize: 28, height: 1.2, fontWeight: FontWeight.w700, color: AppColors.ink),
      titleLarge: TextStyle(fontSize: 22, height: 1.25, fontWeight: FontWeight.w700, color: AppColors.ink),
      titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink),
      bodyLarge: TextStyle(fontSize: 15, height: 1.45, color: AppColors.ink),
      bodyMedium: TextStyle(fontSize: 14, height: 1.4, color: AppColors.ink),
      bodySmall: TextStyle(fontSize: 12, height: 1.4, color: AppColors.muted),
    ),
  );
}
