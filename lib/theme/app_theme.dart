import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Paleta y tema base de Alacena (inspirado en Cal AI + Today's Count),
/// con superficies tipo "vidrio" (Gaussian blur) y navegación estilo iOS.
abstract final class AppColors {
  static const background = Color(0xFFF7F5F0);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceMuted = Color(0xFFEFECE4);
  static const border = Color(0xFFE6E1D6);

  static const textPrimary = Color(0xFF18181B);
  static const textSecondary = Color(0xFF71717A);
  static const textTertiary = Color(0xFFA1A1AA);

  static const primary = Color(0xFF16A34A); // Verde fresco / cero desperdicio
  static const cameraAccent = Color(0xFF2563EB); // Botón flotante de escaneo

  // Macros y métricas
  static const calories = Color(0xFFF97316);
  static const protein = Color(0xFFE11D48);
  static const carbs = Color(0xFFF59E0B);
  static const fat = Color(0xFF3B82F6);

  // Disponibilidad de ingredientes
  static const have = Color(0xFF16A34A);
  static const low = Color(0xFFF59E0B);
  static const missing = Color(0xFFE11D48);

  // Vidrio (glassmorphism)
  static const glassFill = Color(0xB3FFFFFF); // blanco 70 %
  static const glassFillStrong = Color(0xD9FFFFFF); // blanco 85 %
  static const glassStroke = Color(0x99FFFFFF); // brillo del borde
  static const glassShadow = Color(0x14000000);

  // Manchas de color detrás del vidrio (para que el blur se note)
  static const blobGreen = Color(0x5586EFAC);
  static const blobOrange = Color(0x55FDBA74);
  static const blobBlue = Color(0x4493C5FD);
}

/// Medidas compartidas.
abstract final class AppRadii {
  static const card = 20.0;
  static const pill = 999.0;
  static const blurSigma = 24.0;
}

/// Tipografía con jerarquía tipo iOS (large title, headline, body, footnote).
abstract final class AppText {
  static const largeTitle = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
    color: AppColors.textPrimary,
  );
  static const title = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
    color: AppColors.textPrimary,
  );
  static const headline = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.2,
    color: AppColors.textPrimary,
  );
  static const body = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w400,
    color: AppColors.textPrimary,
  );
  static const footnote = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w400,
    color: AppColors.textSecondary,
  );
  static const caption = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
    color: AppColors.textSecondary,
  );
}

abstract final class AppTheme {
  static ThemeData get light => ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          surface: AppColors.surface,
        ),
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        cardTheme: CardThemeData(
          color: AppColors.surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.card),
            side: const BorderSide(color: AppColors.border),
          ),
        ),
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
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
        cupertinoOverrideTheme: const CupertinoThemeData(
          primaryColor: AppColors.primary,
          barBackgroundColor: Color(0xCCF7F5F0),
          scaffoldBackgroundColor: AppColors.background,
          textTheme: CupertinoTextThemeData(
            navLargeTitleTextStyle: AppText.largeTitle,
            navTitleTextStyle: AppText.headline,
          ),
        ),
      );
}
