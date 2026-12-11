import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/services.dart';
import '../../widgets/glass_sheet.dart';
import '../home/cubit/pantry_cubit.dart';
import '../home/cubit/profile_cubit.dart';
import '../home/scan_launcher.dart';
import '../home/cubit/day_log_cubit.dart';
import 'capture_screen.dart';
import 'meal_result_screen.dart';
import 'review_screen.dart';

/// Implementación de Anne del contrato `ScanLauncher` (de Natanael).
///
/// Natanael solo cambia en `HomeProviders`:
/// ```dart
/// scanLauncher: const CaptureScanLauncher(),
/// ```
/// Flujo: foto → agentes trabajando → revisión → `importDetected` → vuelve a
/// donde estaba el usuario con un aviso "N ingredientes agregados".
class CaptureScanLauncher extends ScanLauncher {
  const CaptureScanLauncher({this.pickImage});

  /// Solo para pruebas; por defecto usa `image_picker`.
  final ImageBytesPicker? pickImage;

  @override
  Future<void> launch(BuildContext context, ScanKind kind) {
    switch (kind) {
      case ScanKind.catalog:
        // El catálogo es de Natanael: se usa su hoja tal cual.
        return const PendingScanLauncher().launch(context, kind);
      case ScanKind.mealPhoto:
        return openMealCapture(context, pickImage: pickImage);
      case ScanKind.packagePhoto:
        return openMealCapture(context, pickImage: pickImage, packaged: true);
      case ScanKind.pantryPhoto:
        return _openPantry(context, receipt: false, pickImage: pickImage);
      case ScanKind.receiptPhoto:
        return _openPantry(context, receipt: true, pickImage: pickImage);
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
              ? 'Apunta a la tabla nutricional del envoltorio. Leemos la etiqueta y calculamos por porción.'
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

/// Saca todas las pantallas de captura (captura, progreso, revisión).
void _closeCapture(NavigatorState navigator) {
  navigator.popUntil(
    (route) => route.settings.name == _captureRoute || route.isFirst,
  );
  if (navigator.canPop()) navigator.pop();
}

Future<void> _openPantry(
  BuildContext context, {
  required bool receipt,
  ImageBytesPicker? pickImage,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final ai = _aiFrom(context);
  final settings = _read<ProfileCubit>(context)?.state.settings;
  final pantry = _read<PantryCubit>(context);
  final source = receipt ? PantrySource.receipt : PantrySource.photo;

  return navigator.push(
    MaterialPageRoute<void>(
      settings: const RouteSettings(name: _captureRoute),
      builder: (_) => ChangeNotifierProvider<AiOrchestratorService>.value(
        value: ai,
        child: CaptureScreen(
          title: receipt ? 'Foto del ticket' : 'Foto de tu alacena',
          initialMode: ScanMode.pantry,
          lockMode: true,
          pickImage: pickImage,
          intro: receipt
              ? 'Toma una foto clara del ticket. Los agentes leen lo que '
                    'compraste y lo suman a tu despensa.'
              : null,
          initialPeople: settings?.householdSize,
          initialRestrictions: {
            if (settings != null &&
                (settings.diet == DietType.vegetarian || settings.diet == DietType.vegan))
              'Vegetariano',
          },
          hiddenNotes: _hiddenNotes(settings, receipt: receipt),
          resultActionLabel: 'Revisar ingredientes',
          onResult: (result) => navigator.push(
            MaterialPageRoute<void>(
              builder: (_) => ReviewScreen(
                title: receipt ? 'Revisar ticket' : 'Revisar',
                items: result.ingredients,
                expiryWarningDays: settings?.expiryWarningDays ?? 3,
                onRetake: () => navigator.popUntil(
                  (route) =>
                      route.settings.name == _captureRoute || route.isFirst,
                ),
                onConfirm: (items) async {
                  final added = pantry == null
                      ? items.length
                      : await pantry.importDetected(items, source: source);
                  _closeCapture(navigator);
                  if (context.mounted) {
                    showToast(
                      context,
                      added == 1
                          ? '1 ingrediente agregado a tu despensa'
                          : '$added ingredientes agregados a tu despensa',
                    );
                  }
                },
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Contexto para la IA que el usuario no ve: ticket y alimentos a evitar.
String _hiddenNotes(ProfileSettings? settings, {required bool receipt}) {
  return [
    if (receipt)
      'Es la foto de un ticket de compra: lista solo los productos '
          'comprados como ingredientes, con su cantidad.',
    if (settings != null && settings.diet.aiNote.isNotEmpty) settings.diet.aiNote,
    if (settings != null && settings.excludedIngredients.isNotEmpty)
      'Evitar: ${settings.excludedIngredients.join(', ')}.',
  ].join('\n');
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
