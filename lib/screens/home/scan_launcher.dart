import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../widgets/widgets.dart';
import '../capture/scan_options_sheet.dart';

/// Qué se fotografía: el plato o la etiqueta de un paquete.
enum ScanKind { mealPhoto, packagePhoto }

/// Abre la cámara y registra lo analizado en el Diario (lo implementa `capture`).
abstract class ScanLauncher {
  const ScanLauncher();

  Future<void> launch(BuildContext context, ScanKind kind);
}

/// Sin módulo de captura (pruebas): avisa en vez de abrir la cámara.
class PendingScanLauncher extends ScanLauncher {
  const PendingScanLauncher();

  @override
  Future<void> launch(BuildContext context, ScanKind kind) async =>
      showToast(context, 'El análisis de comidas llega pronto', icon: CupertinoIcons.camera);
}
/// Hoja de opciones del botón de cámara (diseño de Anne en `capture`).
Future<void> showScanActions(BuildContext context) async {
  final launcher = context.read<ScanLauncher>();
  final kind = await showScanOptionsSheet(context);
  if (kind != null && context.mounted) {
    await launcher.launch(context, kind);
  }
}
