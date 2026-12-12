import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';
import '../home/scan_launcher.dart';
import 'widgets/ui_kit.dart';

/// Hoja "¿Qué quieres escanear?" con el estilo de Alacena.
///
/// Reemplaza la `CupertinoActionSheet` con emojis: una tarjeta con título,
/// filas con ícono de color de la paleta y una tarjeta aparte para
/// "Cancelar". Se adapta sola a modo claro y oscuro (`AppColors`).
/// Devuelve la opción elegida o `null` si se cancela.
///
/// Para usarla, en `showScanActions` (`lib/screens/home/scan_launcher.dart`):
/// ```dart
/// final kind = await showScanOptionsSheet(context);
/// ```
Future<ScanKind?> showScanOptionsSheet(BuildContext context) {
  return Navigator.of(context, rootNavigator: true).push(_ScanOptionsRoute());
}

class _ScanOption {
  const _ScanOption({
    required this.kind,
    required this.label,
    required this.icon,
    required this.color,
  });

  final ScanKind kind;
  final String label;
  final IconData icon;
  final Color color;
}

List<_ScanOption> _options() => [
      _ScanOption(
        kind: ScanKind.mealPhoto,
        label: 'Foto de lo que vas a comer',
        icon: Icons.adjust_rounded,
        color: AppColors.calories,
      ),
      _ScanOption(
        kind: ScanKind.packagePhoto,
        label: 'Foto de un envoltorio o paquete',
        icon: Icons.subtitles_outlined,
        color: AppColors.carbs,
      ),
      _ScanOption(
        kind: ScanKind.pantryPhoto,
        label: 'Foto de la alacena',
        icon: Icons.crop_free_rounded,
        color: AppColors.primary,
      ),
      _ScanOption(
        kind: ScanKind.receiptPhoto,
        label: 'Foto del ticket de compra',
        icon: Icons.receipt_long_outlined,
        color: AppColors.fat,
      ),
      _ScanOption(
        kind: ScanKind.catalog,
        label: 'Elegir del catálogo',
        icon: Icons.grid_view_outlined,
        color: AppColors.textSecondary,
      ),
    ];

/// Separación entre la tarjeta de opciones y la de "Cancelar".
const double _gap = 8;

/// Margen mínimo entre la tarjeta y los bordes de la pantalla.
const double _screenMargin = 24;

/// Ancho máximo: compacta en celular y no se estira en el navegador.
const double _maxWidth = 360;

/// Ruta propia para controlar la animación: aparece centrada con fundido y
/// un leve crecimiento (de 96 % a 100 %) en 300 ms y sale en 200 ms. Con
/// "reducir movimiento" solo queda el fundido.
class _ScanOptionsRoute extends PopupRoute<ScanKind> {
  @override
  Color get barrierColor => const Color(0x66000000);

  @override
  bool get barrierDismissible => true;

  @override
  String get barrierLabel => 'Cerrar';

  @override
  Duration get transitionDuration => kEnterDuration;

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 200);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return SafeArea(
      minimum: const EdgeInsets.all(_screenMargin),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxWidth),
          child: const ScanOptionsPanel(),
        ),
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(
      parent: animation,
      curve: kEaseEmphasized,
      reverseCurve: kEaseEmphasized.flipped,
    );
    final fade = FadeTransition(opacity: curved, child: child);
    if (reduceMotionOf(context)) return fade;
    return ScaleTransition(
      scale: Tween(begin: 0.96, end: 1.0).animate(curved),
      child: fade,
    );
  }
}

/// Contenido de la hoja: tarjeta de opciones + tarjeta "Cancelar".
class ScanOptionsPanel extends StatelessWidget {
  const ScanOptionsPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final options = _options();
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SheetCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Header(),
                  for (final option in options) ...[
                    const _RowDivider(),
                    _OptionRow(option: option),
                  ],
                ],
              ),
            ),
            const SizedBox(height: _gap),
            const _SheetCard(child: _CancelRow()),
          ],
        ),
      ),
    );
  }
}

/// Tarjeta de la hoja: superficie del tema, radio 20 y sombras en capas
/// (en oscuro, anillo blanco al 8 % para que se note el borde).
class _SheetCard extends StatelessWidget {
  const _SheetCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(kCardRadius);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: radius,
        boxShadow: betterSurfaceShadows(context),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Material(type: MaterialType.transparency, child: child),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              '¿Qué quieres escanear?',
              style: AppText.headline.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 2),
          Text('Tu comida o los insumos de tu despensa', style: AppText.footnote),
        ],
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return Divider(height: 1, thickness: 1, color: AppColors.border);
  }
}

/// Fila presionable con resaltado inmediato (solo color de fondo, 120 ms).
class _PressableRow extends StatefulWidget {
  const _PressableRow({
    required this.semanticsLabel,
    required this.onTap,
    required this.child,
  });

  final String semanticsLabel;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_PressableRow> createState() => _PressableRowState();
}

class _PressableRowState extends State<_PressableRow> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final track = AppColors.track;
    final highlight = _pressed
        ? track
        : _hovered
            ? track.withValues(alpha: track.a * 0.5)
            : track.withValues(alpha: 0);
    return Semantics(
      button: true,
      label: widget.semanticsLabel,
      excludeSemantics: true,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onTap();
        },
        onHighlightChanged: (value) => setState(() => _pressed = value),
        // En Flutter solo el mouse dispara hover (no se queda pegado en touch).
        onHover: (value) => setState(() => _hovered = value),
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        splashColor: Colors.transparent,
        focusColor: track,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          color: highlight,
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          alignment: AlignmentDirectional.centerStart,
          child: widget.child,
        ),
      ),
    );
  }
}

class _OptionRow extends StatelessWidget {
  const _OptionRow({required this.option});

  final _ScanOption option;

  @override
  Widget build(BuildContext context) {
    return _PressableRow(
      semanticsLabel: option.label,
      onTap: () => Navigator.of(context).pop(option.kind),
      child: Row(
        children: [
          Icon(option.icon, size: 22, color: option.color),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              option.label,
              style: AppText.body.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CancelRow extends StatelessWidget {
  const _CancelRow();

  @override
  Widget build(BuildContext context) {
    return _PressableRow(
      semanticsLabel: 'Cancelar',
      onTap: () => Navigator.of(context).pop(),
      child: Center(
        child: Text(
          'Cancelar',
          style: AppText.body.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}
