import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'screens/auth/auth.dart';
import 'screens/capture/capture.dart';
import 'screens/home/app_shell.dart';
import 'screens/home/home_providers.dart';
import 'screens/nutrition/nutrition_module.dart';
import 'screens/tips/tips.dart';
import 'services/services.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // App pensada para celular: solo vertical y barra de estado con íconos oscuros.
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );
  runApp(const AlacenaApp());
}

class AlacenaApp extends StatefulWidget {
  const AlacenaApp({super.key});

  @override
  State<AlacenaApp> createState() => _AlacenaAppState();
}

class _AlacenaAppState extends State<AlacenaApp> {
  @override
  void initState() {
    super.initState();
    ThemeController.instance.load();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ThemeController.instance,
      builder: (context, _) {
        final dark = ThemeController.instance.resolve(
          MediaQuery.platformBrightnessOf(context),
        );
        ThemeController.apply(context, dark);
        return _app();
      },
    );
  }

  Widget _app() {
    // Los providers van por encima de MaterialApp para que las hojas y
    // diálogos (Navigator raíz) también accedan a los cubits.
    return ChangeNotifierProvider<AuthService>(
      create: (_) => AuthService(),
      child: HomeProviders(
        scanLauncher: const CaptureScanLauncher(),
        child: MaterialApp(
          title: 'Alacena',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(),
          home: AuthGate(
            // Android: botón de Alacena + selector de cuentas de Google.
            onGoogleSignIn: (auth) => auth.signInWithGoogle(),
            // Web: botón oficial de Google (null fuera de web).
            googleButtonBuilder: googleWebButtonBuilder,
            signedInBuilder: (_) => AppShell(
              nutritionBuilder: nutritionScreenBuilder,
              tipsBuilder: (_) => const TipsScreen(),
            ),
          ),
        ),
      ),
    );
  }
}
