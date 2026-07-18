import 'package:flutter/material.dart';

/// Colores semánticos de dinero, usados en toda la app.
const Color incomeColor = Color(0xFF4ADE80); // verde ingresos
const Color expenseColor = Color(0xFFF57F7F); // rojo gastos

/// Tema oscuro Material 3 con acento esmeralda y superficies muy oscuras
/// con un leve tinte verde.
ThemeData buildDarkTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF2EBD85),
    brightness: Brightness.dark,
  ).copyWith(
    surface: const Color(0xFF0E1412),
    surfaceContainerLowest: const Color(0xFF0B100E),
    surfaceContainerLow: const Color(0xFF151D1A),
    surfaceContainer: const Color(0xFF1A2320),
    surfaceContainerHigh: const Color(0xFF212B27),
    surfaceContainerHighest: const Color(0xFF28332E),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLow,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      indicatorColor: scheme.primaryContainer,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant.withValues(alpha: 0.35),
      space: 1,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
    ),
  );
}
