import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../cubit/profile_cubit.dart';
import 'hydration_cubit.dart';

/// Tarjeta de Inicio: agua de hoy contra la meta, con +/- de un vaso.
class HydrationCard extends StatelessWidget {
  const HydrationCard({super.key});

  @override
  Widget build(BuildContext context) {
    final goal = context.select(
      (ProfileCubit c) => c.state.settings.hydrationGoalMl,
    );
    final ml = context.watch<HydrationCubit>().state;
    final cubit = context.read<HydrationCubit>();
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
                          ? '¡Meta cumplida! 🎉'
                          : '$glasses ${glasses == '1' ? 'vaso' : 'vasos'} de ${HydrationCubit.glassMl} ml',
                      style: AppText.footnote.copyWith(
                        fontSize: 12.5,
                        fontFeatures: AppType.tabular,
                      ),
                    ),
                  ],
                ),
              ),
              Semantics(
                label: 'Agua de hoy: $ml de $goal mililitros',
                excludeSemantics: true,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$ml',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: AppColors.water,
                        ),
                      ),
                      TextSpan(
                        text: ' / $goal ml',
                        style: AppText.footnote.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  style: const TextStyle(fontFeatures: AppType.tabular),
                ),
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
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: PillButton(
                  label: 'Vaso (${HydrationCubit.glassMl} ml)',
                  icon: CupertinoIcons.plus,
                  color: AppColors.waterButton,
                  expand: true,
                  onPressed: () => cubit.add(HydrationCubit.glassMl),
                ),
              ),
              const SizedBox(width: 8),
              PillButton(
                label: 'Quitar',
                icon: CupertinoIcons.minus,
                primary: false,
                color: AppColors.water,
                onPressed: ml == 0
                    ? null
                    : () => cubit.add(-HydrationCubit.glassMl),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
