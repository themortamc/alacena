import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'pressable.dart';

/// Tarjeta sólida de Inicio: superficie blanca (o café en oscuro), borde
/// fino y una sombra muy suave solo en modo claro. Radio 20 y padding 18.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  static List<BoxShadow> get shadow => AppColors.dark
      ? const []
      : const [
          BoxShadow(
            color: Color(0x0A141814),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ];

  @override
  Widget build(BuildContext context) {
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.card),
        border: Border.all(color: AppColors.line),
        boxShadow: shadow,
      ),
      child: Padding(padding: padding, child: child),
    );
    if (onTap == null) return card;
    return Pressable(onTap: onTap, pressedScale: 0.98, child: card);
  }
}

/// Botón circular de 44 px (carrito, flecha "abrir").
class IconCircleButton extends StatelessWidget {
  const IconCircleButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.badge,
    this.iconSize = 20,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String semanticLabel;
  final double iconSize;

  /// Número en la burbuja naranja (se oculta con 0 o null).
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final count = badge ?? 0;
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Pressable(
        onTap: onPressed,
        pressedScale: 0.96,
        child: SizedBox.square(
          dimension: 44,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.line),
                    boxShadow: AppCard.shadow,
                  ),
                  child: Icon(
                    icon,
                    size: iconSize,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Positioned(
                right: -3,
                top: -3,
                child: AnimatedScale(
                  scale: count > 0 ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  child: Container(
                    height: 20,
                    constraints: const BoxConstraints(minWidth: 20),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.accentStrong,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                      border: Border.all(color: AppColors.background, width: 2),
                    ),
                    child: Text(
                      '$count',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        height: 1,
                        fontFeatures: AppType.tabular,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fila de encabezado de sección con texto de apoyo opcional a la derecha.
class SectionRow extends StatelessWidget {
  const SectionRow({super.key, required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 0, 2, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(child: Text(title, style: AppType.section)),
          if (trailing != null)
            Text(trailing!, style: AppText.footnote.copyWith(fontSize: 12.5)),
        ],
      ),
    );
  }
}

/// Ícono suelto (sin fondo) en una caja cuadrada fija, para que los títulos
/// de al lado queden alineados aunque cambie el glifo.
class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    required this.color,
    this.size = 28,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Center(
        child: Icon(icon, size: size * 0.86, color: color),
      ),
    );
  }
}
