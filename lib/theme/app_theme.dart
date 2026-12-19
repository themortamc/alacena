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

  /// Borde fino de tarjetas y separadores.
  static Color get line => _p(const Color(0x17161B17), const Color(0x14FFFFFF));

  static Color get textPrimary =>
      _p(const Color(0xFF141915), const Color(0xFFF5F5F7));
  static Color get textSecondary =>
      _p(const Color(0xFF58615A), const Color(0xFFA1A1AA));
  static Color get textTertiary =>
      _p(const Color(0xFF838B85), const Color(0xFF7C7C85));

  /// Superficie invertida (día elegido, chips activos) y su texto. Siempre
  /// contrastan: texto claro sobre oscuro en modo claro y al revés en oscuro.
  static Color get inverse =>
      _p(const Color(0xFF141915), const Color(0xFFF5F5F7));
  static Color get onInverse =>
      _p(const Color(0xFFFFFFFF), const Color(0xFF0A0A0B));
  static Color get onInverseMuted =>
      _p(const Color(0xB3FFFFFF), const Color(0xFF71717A));

  /// Acento de eyebrows, íconos clave y estados activos: naranja cálido en
  /// claro, verde en oscuro.
  static Color get accent =>
      _p(const Color(0xFFEA580C), const Color(0xFF22C55E));
  static Color get accentStrong =>
      _p(const Color(0xFFC2410C), const Color(0xFF16A34A));
  static Color get accentSoft =>
      _p(const Color(0xFFFFEDD5), const Color(0x2622C55E));
  static Color get accentBorder =>
      _p(const Color(0xFFFDBA74), const Color(0x5C22C55E));

  /// Raya bajo las fechas del selector semanal: naranja en ambos modos.
  static Color get dateMark =>
      _p(const Color(0xFFEA580C), const Color(0xFFFB923C));

  /// Ámbar de aviso.
  static Color get warn => _p(const Color(0xFFC2780A), const Color(0xFFFBBF24));
  static Color get warnSoft =>
      _p(const Color(0xFFFEF3C7), const Color(0x29F59E0B));
  static Color get warnBorder =>
      _p(const Color(0xFFFCD34D), const Color(0x52FBBF24));

  /// Botones: verde botánico relleno y tonal suave.
  static Color get buttonPrimary =>
      _p(const Color(0xFF15803D), const Color(0xFF16A34A));
  static Color get tonal =>
      _p(const Color(0xFFD7ECD8), const Color(0xFF242427));
  static Color get onTonal =>
      _p(const Color(0xFF14532D), const Color(0xFFF5F5F7));
  static Color get tonalBorder =>
      _p(const Color(0x2915803D), const Color(0x1FFFFFFF));

  /// Azul de hidratación.
  static Color get water =>
      _p(const Color(0xFF2563EB), const Color(0xFF60A5FA));
  static Color get waterSoft =>
      _p(const Color(0xFFDBEAFE), const Color(0x2960A5FA));

  /// Anillo de agua del Diario: cian, para no confundirse con el azul de grasas.
  static Color get ringWater => _p(const Color(0xFF0891B2), const Color(0xFF22D3EE));

  /// Relleno de botón azul: siempre profundo para que el texto blanco contraste.
  static Color get waterButton => const Color(0xFF2563EB);

  /// Verde fresco.
  static Color get primary => _p(const Color(0xFF16A34A), const Color(0xFF22C55E));

  /// Botón flotante de escaneo.
  static Color get cameraAccent =>
      _p(const Color(0xFF2563EB), const Color(0xFF3B82F6));

  // Macros y métricas
  static Color get calories =>
      _p(const Color(0xFFF97316), const Color(0xFFFF9F0A));
  static Color get protein =>
      _p(const Color(0xFFE11D48), const Color(0xFFFF375F));
  static Color get carbs =>
      _p(const Color(0xFFF59E0B), const Color(0xFFFBBF24));
  static Color get fat => _p(const Color(0xFF3B82F6), const Color(0xFF60A5FA));

  // Disponibilidad de ingredientes
  static Color get have => primary;
  static Color get low => carbs;
  static Color get missing => protein;

  // Vidrio (glassmorphism)
  static Color get glassFill => _p(const Color(0xB3FFFFFF), const Color(0x1FFFFFFF)); // claro 70 %; oscuro: vidrio 12 % sobre negro
  static Color get glassFillStrong => _p(const Color(0xD9FFFFFF), const Color(0x29FFFFFF)); // claro 85 %; oscuro 16 %
  static Color get glassStroke => _p(const Color(0x99FFFFFF), const Color(0x14FFFFFF));
  /// Borde de vidrio líquido: brillo arriba a la izquierda que se apaga hacia abajo.
  static Color get glassRim => _p(const Color(0xCCFFFFFF), const Color(0x59FFFFFF));
  static Color get glassShadow => _p(const Color(0x14000000), const Color(0x66000000));

  /// Línea fina (bordes de barras y separadores).
  static Color get divider =>
      _p(const Color(0x1F000000), const Color(0x33FFFFFF));

  /// Pista de anillos y barras de progreso.
  static Color get track =>
      _p(const Color(0x14000000), const Color(0x26FFFFFF));

  // Manchas de color detrás del vidrio (para que el blur se note). En oscuro
  // no hay brillo: fondo negro plano.
  static Color get blobGreen =>
      _p(const Color(0x4786EFAC), const Color(0x00000000));
  static Color get blobOrange =>
      _p(const Color(0x3DFDBA74), const Color(0x00000000));
  static Color get blobBlue =>
      _p(const Color(0x3393C5FD), const Color(0x00000000));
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

/// Tipografía editorial de Inicio: eyebrow naranja + título display.
abstract final class AppType {
  static const tabular = [FontFeature.tabularFigures()];

  /// "ALACENA", "TU DESPENSA": 11 px, 700, tracking 0.08 em, naranja.
  static TextStyle get eyebrow => TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.9,
    height: 1.2,
    color: AppColors.textSecondary,
  );

  /// Título de pantalla: 30 px, 700, tracking -0.035 em.
  static TextStyle get display => TextStyle(
    fontSize: 30,
    fontWeight: FontWeight.w700,
    letterSpacing: -1.05,
    height: 1.15,
    color: AppColors.textPrimary,
  );

  /// Encabezado de sección ("¿Qué quieres cocinar?").
  static TextStyle get section => TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.34,
    color: AppColors.textPrimary,
  );

  /// Número grande de KPI (ej. 14 insumos).
  static TextStyle get bigNumber => TextStyle(
    fontSize: 46,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.8,
    height: 1,
    color: AppColors.textPrimary,
    fontFeatures: tabular,
  );

  /// Texto de controles (botones, tabs, chips): 14 px, 700.
  static TextStyle get label => TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.14,
    color: AppColors.textPrimary,
  );

  /// Texto de apoyo: 13.5 px en gris cálido.
  static TextStyle get support => TextStyle(
    fontSize: 13.5,
    fontWeight: FontWeight.w500,
    height: 1.35,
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
      barBackgroundColor: AppColors.dark
          ? const Color(0xCC0A0A0B)
          : const Color(0xCCF7F5F0),
      scaffoldBackgroundColor: AppColors.background,
      textTheme: CupertinoTextThemeData(
        navLargeTitleTextStyle: AppText.largeTitle.copyWith(inherit: false),
        navTitleTextStyle: AppText.headline.copyWith(inherit: false),
      ),
    ),
  );
}
