import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/services.dart';
import '../../theme/app_theme.dart';
import '../auth/auth.dart';
import '../home/app_shell.dart';
import '../home/home_providers.dart';
import 'capture.dart';

/// Vista previa de la app con las pantallas de Anne conectadas, sin tocar
/// `lib/main.dart`.
///
/// ```bash
/// flutter run -d chrome -t lib/screens/capture/preview_main.dart
/// ```
///
/// Login → Inicio real (Natanael) → botón de cámara → captura → progreso →
/// revisión → despensa.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final aiConfig = AiConfigService();
  await aiConfig.load();
  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthService(),
      child: HomeProviders(
        aiConfig: aiConfig,
        scanLauncher: const CaptureScanLauncher(),
        child: MaterialApp(
          title: 'Alacena · vista previa',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: AuthGate(signedInBuilder: (_) => const AppShell()),
        ),
      ),
    ),
  );
}
