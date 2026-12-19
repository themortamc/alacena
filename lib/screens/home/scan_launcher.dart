import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../widgets/widgets.dart';
import '../capture/scan_options_sheet.dart';
import 'pantry/catalog_sheet.dart';

/// Formas de cargar insumos a la despensa.
enum ScanKind { pantryPhoto, receiptPhoto, mealPhoto, packagePhoto, catalog }

/// Contrato para abrir la captura con cámara.
///
/// El módulo `capture` (Anne) debe implementar esta clase:
/// 1. Tomar la foto (alacena o ticket) y analizarla con `AiOrchestratorService`.
/// 2. Mostrar **su propia pantalla de revisión** para que el usuario corrija
///    nombres/cantidades y descarte lo que la IA detectó mal.
/// 3. Recién al confirmar, llamar a
///    `context.read<PantryCubit>().importDetected(items, source: PantrySource.photo | PantrySource.receipt)`.
/// La despensa confía en que lo recibido ya fue revisado.
abstract class ScanLauncher {
  const ScanLauncher();

  Future<void> launch(BuildContext context, ScanKind kind);
}

/// Implementación temporal mientras no existe la pantalla de captura.
class PendingScanLauncher extends ScanLauncher {
  const PendingScanLauncher();

  @override
  Future<void> launch(BuildContext context, ScanKind kind) async {
    if (kind == ScanKind.mealPhoto || kind == ScanKind.packagePhoto) {
      showToast(context, 'El análisis de comidas llega pronto', icon: CupertinoIcons.camera);
      return;
    }
    if (kind == ScanKind.catalog) {
      await showCatalogSheet(context);
      return;
    }
    showToast(
      context,
      kind == ScanKind.pantryPhoto
          ? 'El escaneo de alacena llega pronto'
          : 'El escaneo de tickets llega pronto',
      icon: CupertinoIcons.camera,
    );
  }
}

/// Hoja de opciones del botón de cámara (diseño de Anne en `capture`).
Future<void> showScanActions(BuildContext context) async {
  final launcher = context.read<ScanLauncher>();
  final kind = await showScanOptionsSheet(context);
  if (kind != null && context.mounted) {
    await launcher.launch(context, kind);
  }
}
