import 'package:material_ui/material_ui.dart';

import '../../services/services.dart';
import '../../theme/app_theme.dart';
import 'capture_screen.dart';
import 'widgets/ui_kit.dart';

/// Botón flotante de cámara para Inicio (abajo a la derecha).
///
/// Al tocarlo muestra dos opciones rápidas: "Escanear alacena" y
/// "Escanear plato". Cuando el análisis termina, cierra captura y progreso,
/// vuelve a la pantalla donde está el botón y llama a [onResult].
///
/// Uso (Natanael, en el `Scaffold` de Inicio):
/// ```dart
/// floatingActionButton: ScanFab(onResult: (result) { /* abrir detalle */ }),
/// ```
class ScanFab extends StatelessWidget {
  const ScanFab({super.key, required this.onResult});

  final ValueChanged<AlacenaAnalysisResult> onResult;

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      key: const Key('scan-fab'),
      tooltip: 'Escanear alacena o plato',
      onPressed: () => openScanner(context, onResult: onResult),
      child: const Icon(Icons.photo_camera_outlined),
    );
  }
}

/// Muestra las dos opciones y abre [CaptureScreen] en el modo elegido.
///
/// Sirve también sin [ScanFab], por ejemplo desde una tarjeta vacía de Inicio.
Future<void> openScanner(
  BuildContext context, {
  required ValueChanged<AlacenaAnalysisResult> onResult,
}) async {
  final navigator = Navigator.of(context);
  final origin = ModalRoute.of(context);

  final mode = await showScanOptions(context);
  if (mode == null || !context.mounted) return;

  navigator.push(
    MaterialPageRoute<void>(
      builder: (_) => CaptureScreen(
        initialMode: mode,
        onResult: (result) {
          // Cierra captura y progreso antes de entregar el resultado.
          navigator.popUntil(
            (route) => origin == null ? route.isFirst : route == origin,
          );
          onResult(result);
        },
      ),
    ),
  );
}

/// Hoja inferior con "Escanear alacena" y "Escanear plato".
/// Devuelve el modo elegido, o `null` si se cerró sin elegir.
Future<ScanMode?> showScanOptions(BuildContext context) {
  return showModalBottomSheet<ScanMode>(
    context: context,
    showDragHandle: true,
    // Mismo ancho máximo que ResponsiveShell, para que en web no se desborde.
    constraints: const BoxConstraints(maxWidth: 520),
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(kCardRadius)),
    ),
    builder: (_) => const _ScanOptionsSheet(),
  );
}

class _ScanOptionsSheet extends StatelessWidget {
  const _ScanOptionsSheet();

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '¿Qué quieres escanear?',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            const _ScanOptionTile(
              key: Key('scan-option-pantry'),
              mode: ScanMode.pantry,
              icon: Icons.kitchen_outlined,
              title: 'Escanear alacena',
              subtitle: 'Plan semanal con lo que ya tienes',
              color: AppColors.primary,
            ),
            const SizedBox(height: 8),
            const _ScanOptionTile(
              key: Key('scan-option-meal'),
              mode: ScanMode.meal,
              icon: Icons.restaurant_outlined,
              title: 'Escanear plato',
              subtitle: 'Calorías y macros al instante',
              color: AppColors.calories,
            ),
          ],
        ),
      ),
    );
  }
}

class _ScanOptionTile extends StatelessWidget {
  const _ScanOptionTile({
    super.key,
    required this.mode,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
  });

  final ScanMode mode;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(kControlRadius),
      side: const BorderSide(color: AppColors.border),
    );

    return PressScale(
      child: Material(
        color: AppColors.surface,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(context).pop(mode),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 72),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
