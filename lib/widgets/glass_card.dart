import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'pressable.dart';

/// Tarjeta de vidrio esmerilado (Gaussian blur del fondo + blanco translúcido).
///
/// Usa [blur] = false dentro de listas largas: el blur es costoso en móvil y
/// basta con uno por sección.
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.blur = true,
    this.strong = false,
    this.radius = AppRadii.card,
    this.tint,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool blur;
  final bool strong;
  final double radius;
  final Color? tint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    final content = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tint ?? (strong ? AppColors.glassFillStrong : AppColors.glassFill),
            (tint ?? AppColors.glassFill).withValues(alpha: (tint ?? AppColors.glassFill).a * (strong ? 0.75 : 0.55)),
          ],
        ),
      ),
      child: CustomPaint(
        foregroundPainter: _RimPainter(radius),
        child: Padding(padding: padding, child: child),
      ),
    );

    final Widget card = ClipRRect(
      borderRadius: borderRadius,
      child: blur
          ? BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: AppRadii.blurSigma,
                sigmaY: AppRadii.blurSigma,
              ),
              child: content,
            )
          : content,
    );

    if (onTap == null) return card;
    return Pressable(onTap: onTap, child: card);
  }
}

/// Borde del vidrio líquido: degradé de brillo, fuerte arriba a la izquierda.
class _RimPainter extends CustomPainter {
  _RimPainter(this.radius);
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(0.5), Radius.circular(radius)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.glassRim, AppColors.glassStroke, AppColors.glassRim.withValues(alpha: 0.12)],
          stops: const [0, 0.45, 1],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_RimPainter old) => old.radius != radius;
}
