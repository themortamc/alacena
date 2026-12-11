import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Fondo cálido con manchas de color suaves. Es lo que hace visible el
/// Gaussian blur de las tarjetas de vidrio que van encima.
class GlassBackground extends StatelessWidget {
  const GlassBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: AppColors.background)),
        _Blob(
          color: AppColors.blobGreen,
          diameter: size.width * 1.1,
          left: -size.width * 0.45,
          top: -size.width * 0.35,
        ),
        _Blob(
          color: AppColors.blobOrange,
          diameter: size.width * 0.95,
          left: size.width * 0.45,
          top: size.height * 0.22,
        ),
        _Blob(
          color: AppColors.blobBlue,
          diameter: size.width * 1.0,
          left: -size.width * 0.3,
          top: size.height * 0.62,
        ),
        Positioned.fill(child: child),
      ],
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({
    required this.color,
    required this.diameter,
    required this.left,
    required this.top,
  });

  final Color color;
  final double diameter;
  final double left;
  final double top;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      top: top,
      width: diameter,
      height: diameter,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [color, color.withValues(alpha: 0)],
            ),
          ),
        ),
      ),
    );
  }
}
