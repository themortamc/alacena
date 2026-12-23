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
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.all(Radius.circular(20)),
        border: Border.fromBorderSide(BorderSide(color: AppColors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        challenge.title,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.3,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (description.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          description,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.35,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                if (challenge.completed)
                  _CompletedActions(onReset: onReset)
                else
                  _MarkButton(
                    done: challenge.doneToday,
                    onPressed: challenge.doneToday ? null : onMarkToday,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: const BorderRadius.all(Radius.circular(999)),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(end: progressValue),
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                      builder: (_, v, _) => LinearProgressIndicator(
                        value: v,
                        minHeight: 6,
                        backgroundColor: AppColors.surfaceMuted,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.primary,
                        ),
                        // semanticsValue debe ser numérico: el texto va en el label.
                        semanticsLabel:
                            'Progreso de ${challenge.title}: ${challenge.progress} de ${challenge.target} días',
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '${challenge.progress}/${challenge.target} días',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                    fontFeatures: AppType.tabular,
                  ),
                ),
                if (challenge.streak > 0) ...[
                  const SizedBox(width: 8),
                  _StreakBadge(streak: challenge.streak),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Botón compacto "Marcar hoy" / "Hecho hoy".
class _MarkButton extends StatelessWidget {
  const _MarkButton({required this.done, required this.onPressed});

  final bool done;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      icon: Icon(done ? Icons.check : Icons.add, size: 16),
      label: Text(
        done ? 'Hecho hoy' : 'Marcar hoy',
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.buttonPrimary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.surfaceMuted,
        disabledForegroundColor: AppColors.textSecondary,
        minimumSize: const Size(0, 40),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        shape: const StadiumBorder(),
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
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.local_fire_department,
                size: 16,
                color: AppColors.calories,
              ),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  '$streak',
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
    final badge = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.check_circle, size: 18, color: AppColors.primary),
        const SizedBox(width: 4),
        Text(
          '¡Completado!',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.dark ? AppColors.primary : primaryText,
          ),
        ),
      ],
    );
    if (onReset == null) return badge;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        badge,
        TextButton(
          onPressed: onReset,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.textSecondary,
            minimumSize: const Size(44, 32),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text(
            'Reiniciar',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ],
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
