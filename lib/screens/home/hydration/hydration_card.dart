import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../cubit/day_log_cubit.dart';
import 'hydration_cubit.dart';
import 'hydration_goal.dart';

/// Agua del día elegido contra la meta, con +/- de un vaso.
class HydrationCard extends StatelessWidget {
  const HydrationCard({super.key});

  @override
  Widget build(BuildContext context) {
    final goal = context.select((DayLogCubit c) => HydrationGoal.forWeight(c.state.latestWeight));
    // El día elegido en el selector: se puede corregir el agua de días pasados.
    final day = context.select((DayLogCubit c) => c.state.selectedDay);
    final future = context.select((DayLogCubit c) => c.state.selectedDay.isAfter(c.state.today));
    final cubit = context.read<HydrationCubit>();
    final ml = context.select((HydrationCubit c) => c.on(day));
    final progress = goal == 0 ? 0.0 : (ml / goal).clamp(0.0, 1.0);
    final glasses = (ml / HydrationCubit.glassMl).toStringAsFixed(
      ml % HydrationCubit.glassMl == 0 ? 0 : 1,
    );

    final done = ml >= goal;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              IconTile(icon: CupertinoIcons.drop_fill, color: AppColors.water),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hidratación',
                      style: AppType.label.copyWith(fontSize: 16),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      done
                          ? 'Meta cumplida'
                          : '$glasses ${glasses == '1' ? 'vaso' : 'vasos'} · $ml de $goal ml',
                      style: AppText.footnote.copyWith(
                        fontSize: 12.5,
                        fontFeatures: AppType.tabular,
                      ),
                    ),
                  ],
                ),
              ),
              _RoundButton(
                icon: CupertinoIcons.minus,
                label: 'Quitar un vaso',
                color: AppColors.water,
                onPressed: ml == 0
                    ? null
                    : () => cubit.add(-HydrationCubit.glassMl, day: day),
              ),
              const SizedBox(width: 8),
              _RoundButton(
                icon: CupertinoIcons.plus,
                label: 'Agregar un vaso de ${HydrationCubit.glassMl} ml',
                color: AppColors.waterButton,
                filled: true,
                onPressed: future ? null : () => cubit.add(HydrationCubit.glassMl, day: day),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Barra animada sobre una pista neutra (se ve en blanco y en café).
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: SizedBox(
              height: 8,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(child: ColoredBox(color: AppColors.track)),
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: progress),
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut,
                    builder: (_, v, _) => FractionallySizedBox(
                      alignment: AlignmentDirectional.centerStart,
                      widthFactor: v,
                      child: ColoredBox(color: AppColors.water),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Botón redondo de 40 px para sumar o quitar un vaso.
class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
    this.filled = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: Pressable(
        onTap: onPressed,
        child: AnimatedOpacity(
          opacity: enabled ? 1 : 0.4,
          duration: const Duration(milliseconds: 150),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled ? color : color.withValues(alpha: 0.12),
            ),
            child: Icon(
              icon,
              size: 18,
              color: filled ? CupertinoColors.white : color,
            ),
          ),
        ),
      ),
    );
  }
}
