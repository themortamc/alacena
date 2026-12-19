import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'pressable.dart';

/// Botón tipo píldora.
///
/// - `primary` (por defecto): relleno de color.
/// - `primary: false`: secundario translúcido del mismo color.
/// - `tonal: true`: verde suave con borde fino (par del botón principal en
///   Inicio, ej. "Ver despensa").
/// - `elevated: true`: sombra de color bajo el principal.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.primary = true,
    this.tonal = false,
    this.elevated = false,
    this.color,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool primary;
  final bool tonal;
  final bool elevated;
  final Color? color;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final color = this.color ?? AppColors.primary;
    final isTonal = tonal && !primary;
    final fg = primary
        ? Colors.white
        : isTonal
        ? AppColors.onTonal
        : color;
    final bg = primary
        ? (enabled ? color : color.withValues(alpha: 0.35))
        : isTonal
        ? AppColors.tonal
        : color.withValues(alpha: 0.10);
    final child = AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(
          color: isTonal ? AppColors.tonalBorder : Colors.transparent,
        ),
        boxShadow: primary && elevated && enabled
            ? [
                BoxShadow(
                  color: color.withValues(alpha: AppColors.dark ? 0.28 : 0.20),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            // 2 px menos del lado del ícono para centrarlo ópticamente.
            Transform.translate(
              offset: const Offset(-2, 0),
              child: Icon(icon, size: 18, color: fg),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: AppText.body.copyWith(
                color: fg,
                fontWeight: isTonal || elevated
                    ? FontWeight.w700
                    : FontWeight.w600,
                letterSpacing: -0.14,
              ),
            ),
          ),
        ],
      ),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      child: Pressable(
        onTap: onPressed,
        pressedScale: 0.96,
        // Los secundarios deshabilitados se atenúan (el principal ya cambia
        // su relleno), así se nota que no hay nada que quitar.
        child: AnimatedOpacity(
          opacity: enabled || primary ? 1 : 0.45,
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOut,
          child: child,
        ),
      ),
    );
  }
}
