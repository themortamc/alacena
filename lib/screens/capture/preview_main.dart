import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/services.dart';
import '../../theme/app_theme.dart';
import '../../widgets/responsive_shell.dart';
import '../auth/auth.dart';
import 'capture.dart';

/// Vista previa de las pantallas de Anne, sin tocar `lib/main.dart`.
///
/// ```bash
/// flutter run -d chrome -t lib/screens/capture/preview_main.dart
/// ```
///
/// Login → Inicio de prueba con el botón de cámara → captura → progreso.
/// El Inicio de aquí es solo un marco: el real es de Natanael.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final aiConfig = AiConfigService();
  await aiConfig.load();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        ChangeNotifierProvider.value(value: aiConfig),
        ChangeNotifierProvider(
          create: (_) => AiOrchestratorService(config: aiConfig),
        ),
      ],
      child: MaterialApp(
        title: 'Alacena · vista previa',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: AuthGate(signedInBuilder: (_) => const _PreviewHome()),
      ),
    ),
  );
}

class _PreviewHome extends StatefulWidget {
  const _PreviewHome();

  @override
  State<_PreviewHome> createState() => _PreviewHomeState();
}

class _PreviewHomeState extends State<_PreviewHome> {
  AlacenaAnalysisResult? _last;

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthService>().currentUser;
    final textTheme = Theme.of(context).textTheme;
    final last = _last;

    return ResponsiveShell(
      child: Scaffold(
        appBar: AppBar(
          title: Text('Hola, ${user?.name ?? 'invitado'}'),
          backgroundColor: AppColors.background,
          surfaceTintColor: Colors.transparent,
          actions: [
            IconButton(
              tooltip: 'Cerrar sesión',
              icon: const Icon(Icons.logout),
              onPressed: () => context.read<AuthService>().logout(),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Inicio de prueba. Toca el botón de cámara para escanear '
                  'tu alacena o un plato.',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            if (last != null) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Último resultado',
                        style: textTheme.labelMedium?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        last.summaryTitle,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${last.dailyNutrition.kcal} kcal · '
                        'P ${last.dailyNutrition.proteinGrams} g · '
                        'C ${last.dailyNutrition.carbsGrams} g · '
                        'F ${last.dailyNutrition.fatGrams} g',
                      ),
                      Text(
                        '${last.meals.length} comidas · '
                        '${last.shoppingList.length} cosas para comprar',
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        floatingActionButton: ScanFab(
          onResult: (result) => setState(() => _last = result),
        ),
      ),
    );
  }
}
