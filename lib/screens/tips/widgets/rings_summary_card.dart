import 'dart:math' as math;

import 'package:alacena/screens/tips/tips_models.dart';
import 'package:alacena/screens/tips/widgets/concentric_rings.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Tarjeta resumen con los anillos concéntricos y su leyenda adaptable.
class RingsSummaryCard extends StatelessWidget {
  const RingsSummaryCard({
    super.key,
    required this.summary,
  });

  final TipsSummary summary;

  static const double _stackedBreakpoint = 380;

  @override
  Widget build(BuildContext context) {
    final visibleRings = summary.rings.take(3).toList(growable: false);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.all(Radius.circular(20)),
        border: Border.all(color: AppColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final hasBoundedWidth = constraints.hasBoundedWidth;
          final availableCardWidth = hasBoundedWidth
              ? constraints.maxWidth
              : 400.0;
          final isStacked = availableCardWidth < _stackedBreakpoint;
          final cardPadding = availableCardWidth < 420 ? 16.0 : 20.0;
          final innerWidth = math.max(
            0.0,
            availableCardWidth - 2 - cardPadding * 2,
          );

          final double ringSize;
          final double strokeWidth;
          final double gap;
          final double horizontalGap;
          final double iconSize;

          if (isStacked) {
            ringSize = math.min(180.0, innerWidth);
            strokeWidth = ringSize < 150 ? 11.0 : 14.0;
            gap = ringSize < 150 ? 5.0 : 6.0;
            horizontalGap = 0;
            iconSize = ringSize < 150 ? 28.0 : 32.0;
          } else if (innerWidth < 410) {
            ringSize = 136.0;
            strokeWidth = 11.0;
            gap = 5.0;
            horizontalGap = 16.0;
            iconSize = 28.0;
          } else if (innerWidth < 450) {
            ringSize = 156.0;
            strokeWidth = 12.0;
            gap = 6.0;
            horizontalGap = 18.0;
            iconSize = 30.0;
          } else {
            ringSize = 172.0;
            strokeWidth = 14.0;
            gap = 6.0;
            horizontalGap = 20.0;
            iconSize = 32.0;
          }

          final ringsWidget = ConcentricRings(
            rings: visibleRings,
            size: ringSize,
            strokeWidth: strokeWidth,
            gap: gap,
            center: Icon(
              Icons.eco_rounded,
              color: AppColors.primary,
              size: iconSize,
            ),
          );

          final legendWidget = _RingsLegend(rings: visibleRings);

          final body = isStacked
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: ringsWidget),
                    const SizedBox(height: 16),
                    legendWidget,
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ringsWidget,
                    SizedBox(width: horizontalGap),
                    Expanded(child: legendWidget),
                  ],
                );

          return Padding(
            padding: EdgeInsets.all(cardPadding),
            child: hasBoundedWidth ? body : SizedBox(width: innerWidth, child: body),
          );
        },
      ),
    );
  }
}

class _RingsLegend extends StatelessWidget {
  const _RingsLegend({required this.rings});

  final List<RingMetric> rings;

  @override
  Widget build(BuildContext context) {
    if (rings.isEmpty) {
      return const Text(
        'Aún no hay métricas para mostrar.',
        style: TextStyle(
          fontSize: 13,
          color: AppColors.textSecondary,
          height: 1.35,
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < rings.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _RingLegendRow(ring: rings[i]),
        ],
      ],
    );
  }
}

class _RingLegendRow extends StatelessWidget {
  const _RingLegendRow({required this.ring});

  final RingMetric ring;

  @override
  Widget build(BuildContext context) {
    final dotColor = ConcentricRings.colorForKind(ring.kind);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: SizedBox.square(
            dimension: 10,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ring.label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                  height: 1.3,
                ),
              ),
              Text(
                ring.valueText,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1.3,
                ),
              ),
              if (ring.caption.trim().isNotEmpty)
                Text(
                  ring.caption,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                    height: 1.3,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
