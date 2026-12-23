import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../widgets/widgets.dart';

/// Abre la cámara y registra lo analizado en el Diario (lo implementa `capture`).
abstract class ScanLauncher {
  const ScanLauncher();

  Future<void> launch(BuildContext context);
}

/// Sin módulo de captura (pruebas): avisa en vez de abrir la cámara.
class PendingScanLauncher extends ScanLauncher {
  const PendingScanLauncher();

  @override
  Future<void> launch(BuildContext context) async =>
      showToast(context, 'El análisis de comidas llega pronto', icon: CupertinoIcons.camera);
}

/// Botón de cámara: abre la cámara directo; la IA detecta si es plato o paquete.
Future<void> showScanActions(BuildContext context) => context.read<ScanLauncher>().launch(context);
