import 'package:alacena/screens/tips/tips_models.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Tarjeta interactiva para mostrar y marcar un tip accionable de cero desperdicio.
class TipTile extends StatelessWidget {
  const TipTile({
    super.key,
    required this.tip,
    required this.onToggle,
  });

  final TipItem tip;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 200);
    final detail = tip.detail.trim();
    final hasDetail = detail.isNotEmpty;
    final category = _categoryInfo(tip.category);
    final urgency = _urgencyInfo(tip.urgency);

    return MergeSemantics(
      child: Semantics(
        checked: tip.done,
        enabled: true,
        child: Material(
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: const BorderRadius.all(Radius.circular(20)),
            side: BorderSide(
              color: tip.done
                  ? AppColors.border.withValues(alpha: 0.7)
                  : AppColors.border,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onToggle,
            borderRadius: const BorderRadius.all(Radius.circular(20)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ExcludeSemantics(
                      child: ExcludeFocus(
                        child: Checkbox(
                          value: tip.done,
                          onChanged: (_) => onToggle(),
                          shape: const CircleBorder(),
                          activeColor: AppColors.primary,
                          checkColor: Colors.white,
                          side: BorderSide(
                            color: tip.done
                                ? AppColors.primary
                                : AppColors.textSecondary,
                            width: 2,
                          ),
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 5, bottom: 2),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedDefaultTextStyle(
                              duration: duration,
                              style: TextStyle(
                                fontSize: 15,
                                height: 1.35,
                                fontWeight: tip.done
                                    ? FontWeight.w500
                                    : FontWeight.w600,
                                color: tip.done
                                    ? AppColors.textSecondary
                                    : AppColors.textPrimary,
                                decoration: tip.done
                                    ? TextDecoration.lineThrough
                                    : TextDecoration.none,
                                decorationColor: AppColors.textSecondary,
                              ),
                              child: Text(tip.title),
                            ),
                            if (hasDetail) ...[
                              const SizedBox(height: 4),
                              AnimatedDefaultTextStyle(
                                duration: duration,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.35,
                                  color: AppColors.textSecondary,
                                  decoration: tip.done
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                  decorationColor: AppColors.textSecondary,
                                ),
                                child: Text(detail),
                              ),
                            ],
                            if (urgency != null) ...[
                              const SizedBox(height: 8),
                              _UrgencyBadge(
                                label: urgency.label,
                                color: urgency.color,
                                muted: tip.done,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: tip.done
                              ? AppColors.surfaceMuted
                              : AppColors.primary.withValues(alpha: 0.08),
                          borderRadius: const BorderRadius.all(
                            Radius.circular(10),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(7),
                          child: Icon(
                            category.icon,
                            size: 18,
                            color: tip.done
                                ? AppColors.textSecondary
                                : AppColors.primary,
                            semanticLabel: 'Categoría: ${category.label}',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UrgencyBadge extends StatelessWidget {
  const _UrgencyBadge({
    required this.label,
    required this.color,
    required this.muted,
  });

  final String label;
  final Color color;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final backgroundColor =
        muted ? AppColors.surfaceMuted : color.withValues(alpha: 0.14);
    final borderColor =
        muted ? AppColors.border : color.withValues(alpha: 0.4);
    final textColor =
        muted ? AppColors.textSecondary : _readableAccent(color);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: const BorderRadius.all(Radius.circular(8)),
        border: Border.fromBorderSide(BorderSide(color: borderColor)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            height: 1.25,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ),
    );
  }
}

({IconData icon, String label}) _categoryInfo(TipCategory category) =>
    switch (category) {
      TipCategory.aprovechar => (
        icon: Icons.eco_outlined,
        label: 'Aprovechar',
      ),
      TipCategory.conservar => (
        icon: Icons.kitchen_outlined,
        label: 'Conservar',
      ),
      TipCategory.reutilizar => (
        icon: Icons.recycling,
        label: 'Reutilizar',
      ),
    };

({String label, Color color})? _urgencyInfo(TipUrgency urgency) =>
    switch (urgency) {
      TipUrgency.alta => (label: 'Urgente', color: AppColors.protein),
      TipUrgency.media => (label: 'Pronto', color: AppColors.carbs),
      TipUrgency.baja => null,
    };

Color _readableAccent(Color accent) {
  if (accent.computeLuminance() <= 0.13) {
    return accent;
  }
  final hsl = HSLColor.fromColor(accent);
  var lightness = hsl.lightness * 0.55;
  var candidate = hsl.withLightness(lightness.clamp(0.0, 0.34)).toColor();
  while (candidate.computeLuminance() > 0.13 && lightness > 0.08) {
    lightness -= 0.05;
    candidate = hsl.withLightness(lightness.clamp(0.0, 1.0)).toColor();
  }
  return candidate;
}
