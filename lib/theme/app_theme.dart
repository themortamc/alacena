import 'package:material_ui/material_ui.dart';

/// Paleta y tema base de Alacena (inspirado en Cal AI + Today's Count).
/// Natanael puede ajustar estos valores libremente sin romper otros módulos.
abstract final class AppColors {
  static const background = Color(0xFFF7F5F0);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFEFECE4);
  static const border = Color(0xFFE6E1D6);

  static const textPrimary = Color(0xFF18181B);
  static const textSecondary = Color(0xFF71717A);

  static const primary = Color(0xFF16A34A); // Verde fresco / cero desperdicio
  static const cameraAccent = Color(0xFF2563EB); // Botón flotante de escaneo

  // Macros y métricas
  static const calories = Color(0xFFF97316);
  static const protein = Color(0xFFE11D48);
  static const carbs = Color(0xFFF59E0B);
  static const fat = Color(0xFF3B82F6);
}

abstract final class AppTheme {
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          surface: AppColors.surface,
        ),
        cardTheme: CardThemeData(
          color: AppColors.surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.border),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: AppColors.cameraAccent,
          foregroundColor: Colors.white,
        ),
      );
}
