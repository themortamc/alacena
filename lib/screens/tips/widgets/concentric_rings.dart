import 'dart:math' as math;

import 'package:alacena/screens/tips/tips_models.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Dibuja de 1 a 3 anillos concéntricos animados para métricas de aprovechamiento.
class ConcentricRings extends StatelessWidget {
  const ConcentricRings({
    super.key,
    required this.rings,
    this.size = 180,
    this.strokeWidth = 14,
    this.gap = 6,
    this.center,
  });

  final List<RingMetric> rings;
  final double size;
  final double strokeWidth;
  final double gap;
  final Widget? center;

  /// Devuelve el color asignado en el tema para cada tipo de anillo.
  static Color colorForKind(RingKind kind) => switch (kind) {
    RingKind.aprovechados => AppColors.primary,
    RingKind.meta => AppColors.calories,
    RingKind.ahorro => AppColors.cameraAccent,
  };

  static double _clampProgress(double value) =>
      value.isFinite ? value.clamp(0.0, 1.0).toDouble() : 0.0;

  static String _semanticSummary(List<RingMetric> visibleRings) {
    if (visibleRings.isEmpty) {
      return 'Sin métricas para mostrar';
    }
    return [
      for (final ring in visibleRings) '${ring.label}: ${ring.valueText}',
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final visibleRings = rings.take(3).toList(growable: false);
    final safeSize = math.max(0.0, size);
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 700);
    final count = visibleRings.length;
    final innerDiameter = count == 0
        ? safeSize
        : safeSize - 2 * (count * strokeWidth + (count - 1) * gap);

    return Semantics(
      container: true,
      label: _semanticSummary(visibleRings),
      child: SizedBox.square(
        dimension: safeSize,
        child: Stack(
          alignment: Alignment.center,
          children: [
            _buildAnimatedPaint(
              visibleRings: visibleRings,
              safeSize: safeSize,
              duration: duration,
              index: 0,
              animatedProgresses: const [],
            ),
            if (center != null)
              Center(
                child: innerDiameter > 0
                    ? ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: innerDiameter,
                          maxHeight: innerDiameter,
                        ),
                        child: center,
                      )
                    : center!,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAnimatedPaint({
    required List<RingMetric> visibleRings,
    required double safeSize,
    required Duration duration,
    required int index,
    required List<double> animatedProgresses,
  }) {
    if (index >= visibleRings.length) {
      return CustomPaint(
        size: Size.square(safeSize),
        painter: _ConcentricRingsPainter(
          progresses: animatedProgresses,
          colors: [
            for (final ring in visibleRings) colorForKind(ring.kind),
          ],
          strokeWidth: strokeWidth,
          gap: gap,
          trackColor: AppColors.surfaceMuted,
        ),
      );
    }

    final target = _clampProgress(visibleRings[index].progress);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: target),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return _buildAnimatedPaint(
          visibleRings: visibleRings,
          safeSize: safeSize,
          duration: duration,
          index: index + 1,
          animatedProgresses: [...animatedProgresses, value],
        );
      },
    );
  }
}

class _ConcentricRingsPainter extends CustomPainter {
  _ConcentricRingsPainter({
    required this.progresses,
    required this.colors,
    required this.strokeWidth,
    required this.gap,
    required this.trackColor,
  });

  final List<double> progresses;
  final List<Color> colors;
  final double strokeWidth;
  final double gap;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (strokeWidth <= 0 || size.isEmpty || progresses.isEmpty) {
      return;
    }

    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = (math.min(size.width, size.height) - strokeWidth) / 2;
    if (maxRadius <= 0) {
      return;
    }

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..isAntiAlias = true;

    const startAngle = -math.pi / 2;
    const fullSweep = 2 * math.pi;

    for (var i = 0; i < progresses.length; i++) {
      final radius = maxRadius - i * (strokeWidth + gap);
      if (radius <= 0) {
        continue;
      }

      canvas.drawCircle(center, radius, trackPaint);

      final progress = ConcentricRings._clampProgress(progresses[i]);
      // Evita dibujar un punto residual por StrokeCap.round cuando progress es 0.
      if (progress <= 0) {
        continue;
      }

      final progressPaint = Paint()
        ..color = colors[i]
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;

      // Para 1.0 completo usa drawCircle y evita cortes o costuras en 2*pi.
      if (progress >= 1.0) {
        canvas.drawCircle(center, radius, progressPaint);
      } else {
        final rect = Rect.fromCircle(center: center, radius: radius);
        canvas.drawArc(
          rect,
          startAngle,
          fullSweep * progress,
          false,
          progressPaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ConcentricRingsPainter oldDelegate) {
    if (strokeWidth != oldDelegate.strokeWidth ||
        gap != oldDelegate.gap ||
        trackColor != oldDelegate.trackColor ||
        progresses.length != oldDelegate.progresses.length ||
        colors.length != oldDelegate.colors.length) {
      return true;
    }
    for (var i = 0; i < progresses.length; i++) {
      if (progresses[i] != oldDelegate.progresses[i] ||
          colors[i] != oldDelegate.colors[i]) {
        return true;
      }
    }
    return false;
  }
}
