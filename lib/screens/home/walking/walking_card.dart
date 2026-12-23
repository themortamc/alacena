import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../cubit/day_log_cubit.dart';
import '../diary/day_goal.dart';
import '../domain/calorie_calculator.dart';
import 'walking_cubit.dart';

/// Lo caminado el día elegido: +/- de a 5 minutos, o tocar para elegir los
/// minutos o los pasos en una rueda. Se suma a la meta de ese día.
class WalkingCard extends StatelessWidget {
  const WalkingCard({super.key});

  Future<void> _pick(BuildContext context, DateTime day, int minutes) async {
    const step = WalkingCubit.stepMinutes;
    final cubit = context.read<WalkingCubit>();
    final v = await showWheels(context, 'Caminata', [
      (
        count: WalkingCubit.maxMinutes ~/ step + 1,
        initial: minutes ~/ step,
        label: (i) => i == 0 ? 'Nada' : '${i * step} min · ${CalorieCalculator.steps(i * step)} pasos',
      ),
    ]);
    if (v != null) await cubit.add(v.single * step - minutes, day: day);
  }

  @override
  Widget build(BuildContext context) {
    final day = context.select((DayLogCubit c) => c.state.selectedDay);
    final future = context.select((DayLogCubit c) => c.state.selectedDay.isAfter(c.state.today));
    final cubit = context.read<WalkingCubit>();
    final minutes = context.select((WalkingCubit c) => c.on(day));
    final kcal = watchWalkedKcal(context, day);

    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: !future,
              child: Pressable(
                key: const Key('pick-walk'),
                onTap: future ? null : () => _pick(context, day, minutes),
                pressedScale: 0.98,
                child: Row(
                  children: [
                    IconTile(icon: Icons.directions_walk, color: AppColors.calories),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            minutes == 0 ? 'Caminata' : 'Caminata · $minutes min',
                            style: AppType.label.copyWith(fontSize: 16),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            minutes == 0
                                ? 'Toca para elegir minutos o pasos'
                                : '≈ ${CalorieCalculator.steps(minutes)} pasos${kcal == 0 ? '' : ' · +$kcal kcal a tu meta'}',
                            style: AppText.footnote.copyWith(fontSize: 12.5, fontFeatures: AppType.tabular),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          CounterButton(
            icon: CupertinoIcons.minus,
            label: 'Quitar ${WalkingCubit.stepMinutes} minutos',
            color: AppColors.calories,
            onPressed: minutes == 0 ? null : () => cubit.add(-WalkingCubit.stepMinutes, day: day),
          ),
          const SizedBox(width: 8),
          CounterButton(
            icon: CupertinoIcons.plus,
            label: 'Agregar ${WalkingCubit.stepMinutes} minutos',
            color: AppColors.calories,
            filled: true,
            onPressed: future ? null : () => cubit.add(WalkingCubit.stepMinutes, day: day),
          ),
        ],
      ),
    );
  }
}
