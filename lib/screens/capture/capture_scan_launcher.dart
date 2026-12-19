import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../services/services.dart';
import '../home/scan_launcher.dart';
import '../home/cubit/day_log_cubit.dart';
import 'capture_screen.dart';
import 'meal_result_screen.dart';

/// Abre la cámara para el plato o el paquete: foto → análisis → resultado,
/// que se guarda en el Diario.
class CaptureScanLauncher extends ScanLauncher {
  const CaptureScanLauncher({this.pickImage});

  /// Solo para pruebas; por defecto usa `image_picker`.
  final ImageBytesPicker? pickImage;

  @override
  Future<void> launch(BuildContext context, ScanKind kind) {
    switch (kind) {
      case ScanKind.mealPhoto:
        return openMealCapture(context, pickImage: pickImage);
      case ScanKind.packagePhoto:
        return openMealCapture(context, pickImage: pickImage, packaged: true);
    }
  }
}

/// Abre la foto de un plato (calorías y macros). Termina en la tarjeta de
/// resultado; "Listo" cierra y vuelve a donde estaba el usuario.
Future<void> openMealCapture(
  BuildContext context, {
  ImageBytesPicker? pickImage,
  bool packaged = false,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final ai = _aiFrom(context);
  final log = _read<DayLogCubit>(context);
  return navigator.push(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: _captureRoute),
      builder: (_) => ChangeNotifierProvider<AiOrchestratorService>.value(
        value: ai,
        child: CaptureScreen(
          title: packaged ? 'Foto del paquete' : 'Foto de tu plato',
          packaged: packaged,
          intro: packaged
              ? 'Apunta a la tabla nutricional del envoltorio'
              : null,
          initialMode: ScanMode.meal,
          lockMode: true,
          pickImage: pickImage,
          resultActionLabel: 'Ver detalle',
          onResult: (_) {},
          onResultWithRequest: (result, request) => navigator.push(
            MaterialPageRoute<void>(
              builder: (_) => MultiProvider(
                providers: [
                  ChangeNotifierProvider<AiOrchestratorService>.value(value: ai),
                  if (log != null) BlocProvider<DayLogCubit>.value(value: log),
                ],
                child: MealResultScreen(
                  result: result,
                  request: request,
                  onDone: () => _closeCapture(navigator),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

const _captureRoute = '/capture';

/// Saca todas las pantallas de captura (captura, progreso, resultado).
void _closeCapture(NavigatorState navigator) {
  navigator.popUntil(
    (route) => route.settings.name == _captureRoute || route.isFirst,
  );
  if (navigator.canPop()) navigator.pop();
}

T? _read<T>(BuildContext context) {
  try {
    return context.read<T>();
  } on ProviderNotFoundException {
    return null;
  }
}

AiOrchestratorService? _sharedAi;

/// Usa el servicio de la app si existe; si no, crea uno (una sola vez) con la
/// configuración de IA de `HomeProviders`.
AiOrchestratorService _aiFrom(BuildContext context) {
  final existing = _read<AiOrchestratorService>(context);
  if (existing != null) return existing;
  final config = _read<AiConfigService>(context) ?? (AiConfigService()..load());
  final shared = _sharedAi;
  if (shared != null && identical(shared.config, config)) return shared;
  return _sharedAi = AiOrchestratorService(config: config);
}
