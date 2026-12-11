import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../widgets/widgets.dart';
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

/// Hoja de acciones del botón de cámara (estilo iOS).
Future<void> showScanActions(BuildContext context) async {
  final launcher = context.read<ScanLauncher>();
  final kind = await showCupertinoModalPopup<ScanKind>(
    context: context,
    builder: (ctx) => CupertinoActionSheet(
      title: const Text('¿Qué quieres escanear?'),
      message: const Text('Tu comida o los insumos de tu despensa'),
      actions: [
        CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx, ScanKind.mealPhoto),
          child: const Text('🍽️  Foto de lo que vas a comer'),
        ),
        CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx, ScanKind.packagePhoto),
          child: const Text('🏷️  Foto de un envoltorio o paquete'),
        ),
        CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx, ScanKind.pantryPhoto),
          child: const Text('📷  Foto de la alacena'),
        ),
        CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx, ScanKind.receiptPhoto),
          child: const Text('🧾  Foto del ticket de compra'),
        ),
        CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(ctx, ScanKind.catalog),
          child: const Text('🥕  Elegir del catálogo'),
        ),
      ],
      cancelButton: CupertinoActionSheetAction(
        isDefaultAction: true,
        onPressed: () => Navigator.pop(ctx),
        child: const Text('Cancelar'),
      ),
    ),
  );
  if (kind != null && context.mounted) {
    await launcher.launch(context, kind);
  }
}
