import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../cubit/profile_cubit.dart';
import 'hydration_cubit.dart';

/// Tarjeta de Inicio: agua de hoy contra la meta, con +/- de un vaso.
class HydrationCard extends StatelessWidget {
  const HydrationCard({super.key});

  @override
  Widget build(BuildContext context) {
    final goal = context.select((ProfileCubit c) => c.state.settings.hydrationGoalMl);
    final ml = context.watch<HydrationCubit>().state;
    final cubit = context.read<HydrationCubit>();
    final progress = goal == 0 ? 0.0 : (ml / goal).clamp(0.0, 1.0);
    final glasses = (ml / HydrationCubit.glassMl).toStringAsFixed(ml % HydrationCubit.glassMl == 0 ? 0 : 1);

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('💧', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 8),
              const Expanded(child: Text('Hidratación', style: AppText.headline)),
              Semantics(
                label: 'Agua de hoy: $ml de $goal mililitros',
                child: Text('$ml / $goal ml', style: AppText.footnote),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.pill),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: AppColors.surfaceMuted,
              valueColor: const AlwaysStoppedAnimation(AppColors.fat),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            ml >= goal ? '¡Meta cumplida! 🎉' : '$glasses ${glasses == '1' ? 'vaso' : 'vasos'} de ${HydrationCubit.glassMl} ml',
            style: AppText.footnote,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: PillButton(
                  label: '+ Vaso (${HydrationCubit.glassMl} ml)',
                  icon: CupertinoIcons.drop_fill,
                  color: AppColors.fat,
                  expand: true,
                  onPressed: () => cubit.add(HydrationCubit.glassMl),
                ),
              ),
              const SizedBox(width: 8),
              PillButton(
                label: 'Quitar',
                primary: false,
                onPressed: ml == 0 ? null : () => cubit.add(-HydrationCubit.glassMl),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
