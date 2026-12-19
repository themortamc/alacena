import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Paleta y tema base de Alacena (inspirado en Cal AI + Today's Count),
/// con superficies tipo "vidrio" (Gaussian blur) y navegación estilo iOS.
abstract final class AppColors {
  /// Tema oscuro activo. Lo cambia `ThemeController`; las pantallas leen estos
  /// valores al construirse, así que al cambiarlo se reconstruye toda la app.
  static bool dark = false;

  static Color _p(Color light, Color darkColor) => dark ? darkColor : light;

  static Color get background => _p(const Color(0xFFF7F5F0), const Color(0xFF000000)); // oscuro = AMOLED, negro puro
  static Color get surface => _p(const Color(0xFFFFFFFF), const Color(0xFF141414));
  static Color get surfaceMuted => _p(const Color(0xFFEFECE4), const Color(0xFF222222));
  static Color get border => _p(const Color(0xFFE6E1D6), const Color(0xFF262626));

  static Color get textPrimary => _p(const Color(0xFF18181B), const Color(0xFFF4F4F5));
  static Color get textSecondary => _p(const Color(0xFF71717A), const Color(0xFFA1A1AA));
  static Color get textTertiary => _p(const Color(0xFFA1A1AA), const Color(0xFF71717A));

  /// Verde fresco.
  static Color get primary => _p(const Color(0xFF16A34A), const Color(0xFF22C55E));

  /// Botón flotante de escaneo.
  static Color get cameraAccent => _p(const Color(0xFF2563EB), const Color(0xFF3B82F6));

  // Macros y métricas
  static Color get calories => _p(const Color(0xFFF97316), const Color(0xFFFB923C));
  static Color get protein => _p(const Color(0xFFE11D48), const Color(0xFFFB7185));
  static Color get carbs => _p(const Color(0xFFF59E0B), const Color(0xFFFBBF24));
  static Color get fat => _p(const Color(0xFF3B82F6), const Color(0xFF60A5FA));
  static Color get water => _p(const Color(0xFF0891B2), const Color(0xFF22D3EE));

  // Disponibilidad de ingredientes
  static Color get have => primary;
  static Color get low => carbs;
  static Color get missing => protein;

  // Vidrio (glassmorphism)
  static Color get glassFill => _p(const Color(0xB3FFFFFF), const Color(0xE6141414)); // claro 70 %, oscuro 90 %
  static Color get glassFillStrong => _p(const Color(0xD9FFFFFF), const Color(0xF2141414)); // claro 85 %, oscuro 95 %
  static Color get glassStroke => _p(const Color(0x99FFFFFF), const Color(0x14FFFFFF));
  static Color get glassShadow => _p(const Color(0x14000000), const Color(0x66000000));

  /// Línea fina (bordes de barras y separadores).
  static Color get divider => _p(const Color(0x1F000000), const Color(0x33FFFFFF));

  /// Pista de anillos y barras de progreso.
  static Color get track => _p(const Color(0x14000000), const Color(0x26FFFFFF));

  // Manchas de color detrás del vidrio (para que el blur se note). En oscuro
  // no hay: el fondo AMOLED queda negro puro.
  static Color get blobGreen => _p(const Color(0x5586EFAC), const Color(0x00000000));
  static Color get blobOrange => _p(const Color(0x55FDBA74), const Color(0x00000000));
  static Color get blobBlue => _p(const Color(0x4493C5FD), const Color(0x00000000));
}

/// Medidas compartidas.
abstract final class AppRadii {
  static const card = 20.0;
  static const pill = 999.0;
  static const blurSigma = 24.0;
}

/// Tipografía con jerarquía tipo iOS (large title, headline, body, footnote).
abstract final class AppText {
  static TextStyle get largeTitle => TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
    color: AppColors.textPrimary,
  );
  static TextStyle get title => TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: AppColors.textPrimary,
  );
  static TextStyle get headline => TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    color: AppColors.textPrimary,
  );
  static TextStyle get body => TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );
  static TextStyle get footnote => TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );
  static TextStyle get caption => TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
    color: AppColors.textSecondary,
  );
}

abstract final class AppTheme {
  /// Tema según [AppColors.dark] (el nombre queda por compatibilidad).
  static ThemeData get light => build();

  static ThemeData build() => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: AppColors.dark ? Brightness.dark : Brightness.light,
      surface: AppColors.surface,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.card),
        side: BorderSide(color: AppColors.border),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.cameraAccent,
      foregroundColor: Colors.white,
    ),
    // Transiciones iOS (deslizar para volver) también en Android.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    cupertinoOverrideTheme: CupertinoThemeData(
      primaryColor: AppColors.primary,
      barBackgroundColor: AppColors.dark ? const Color(0xCC15130F) : const Color(0xCCF7F5F0),
      scaffoldBackgroundColor: AppColors.background,
      textTheme: CupertinoTextThemeData(
        navLargeTitleTextStyle: AppText.largeTitle.copyWith(inherit: false),
        navTitleTextStyle: AppText.headline.copyWith(inherit: false),
      ),
    ),
  );
}
