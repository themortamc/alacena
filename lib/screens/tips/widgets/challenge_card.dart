import 'package:alacena/screens/tips/tips_models.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Tarjeta de reto diario o semanal con progreso, racha y acciones.
class ChallengeCard extends StatelessWidget {
  const ChallengeCard({
    super.key,
    required this.challenge,
    required this.onMarkToday,
    this.onReset,
  });

  final Challenge challenge;
  final VoidCallback onMarkToday;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final description = challenge.description.trim();
    final progressValue = challenge.fraction.clamp(0.0, 1.0).toDouble();

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.all(Radius.circular(20)),
        border: Border.fromBorderSide(BorderSide(color: AppColors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              challenge.title,
              style: const TextStyle(
                fontSize: 16,
                height: 1.3,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${challenge.progress}/${challenge.target} días',
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (challenge.streak > 0)
                    _StreakBadge(streak: challenge.streak),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: const BorderRadius.all(Radius.circular(999)),
              child: LinearProgressIndicator(
                value: progressValue,
                minHeight: 8,
                backgroundColor: AppColors.surfaceMuted,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.primary,
                ),
                semanticsLabel: 'Progreso de ${challenge.title}',
                semanticsValue:
                    '${challenge.progress} de ${challenge.target} días',
              ),
            ),
            const SizedBox(height: 14),
            if (challenge.completed)
              _CompletedActions(onReset: onReset)
            else
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: challenge.doneToday ? null : onMarkToday,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.surfaceMuted,
                    disabledForegroundColor: AppColors.textSecondary,
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(14)),
                    ),
                  ),
                  child: Text(
                    challenge.doneToday ? 'Hecho hoy' : 'Marcar hoy',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StreakBadge extends StatelessWidget {
  const _StreakBadge({required this.streak});

  final int streak;

  @override
  Widget build(BuildContext context) {
    final textColor = _readableAccent(AppColors.calories);
    final unit = streak == 1 ? 'día' : 'días';

    return Semantics(
      label: 'Racha de $streak $unit',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.calories.withValues(alpha: 0.14),
          borderRadius: const BorderRadius.all(Radius.circular(8)),
          border: Border.fromBorderSide(
            BorderSide(color: AppColors.calories.withValues(alpha: 0.35)),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.local_fire_department,
                size: 16,
                color: AppColors.calories,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  'Racha: $streak',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                    color: textColor,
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

class _CompletedActions extends StatelessWidget {
  const _CompletedActions({this.onReset});

  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final primaryText = _readableAccent(AppColors.primary);

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: 10,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: const BorderRadius.all(Radius.circular(10)),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 18,
                    color: primaryText,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      '¡Completado!',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (onReset != null)
            OutlinedButton(
              onPressed: onReset,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.textPrimary,
                side: const BorderSide(color: AppColors.border),
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(14)),
                ),
              ),
              child: const Text(
                'Reiniciar',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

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
