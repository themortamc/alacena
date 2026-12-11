import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/home/app_shell.dart';
import 'screens/home/home_providers.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // App pensada para celular: solo vertical y barra de estado con íconos oscuros.
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark.copyWith(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
  ));
  runApp(const AlacenaApp());
}

class AlacenaApp extends StatelessWidget {
  const AlacenaApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Los providers van por encima de MaterialApp para que las hojas y
    // diálogos (Navigator raíz) también accedan a los cubits.
    return HomeProviders(
      child: MaterialApp(
        title: 'Alacena',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const AppShell(),
      ),
    );
  }
}
