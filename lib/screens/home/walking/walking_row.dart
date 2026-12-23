import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../cubit/day_log_cubit.dart';
import '../diary/day_goal.dart';
import '../domain/calorie_calculator.dart';
import 'walking_cubit.dart';

/// Lo caminado el día elegido: +/- de a 10 minutos, o tocar para elegir los
/// minutos o los pasos en una rueda. Se suma a la meta de ese día.
class WalkingRow extends StatelessWidget {
  const WalkingRow({super.key});

  Future<void> _pick(BuildContext context, DateTime day, int minutes) async {
    const step = WalkingCubit.wheelMinutes;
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

    return DayRow(
      key: const Key('pick-walk'),
      icon: Icons.directions_walk,
      color: AppColors.calories,
      title: minutes == 0 ? 'Caminata' : 'Caminata · $minutes min',
      subtitle: minutes == 0
          ? 'Toca para elegir minutos o pasos'
          : '≈ ${CalorieCalculator.steps(minutes)} pasos${kcal == 0 ? '' : ' · +$kcal kcal a tu meta'}',
      onTap: future ? null : () => _pick(context, day, minutes),
      buttons: [
        CounterButton(
          icon: CupertinoIcons.minus,
          label: 'Quitar ${WalkingCubit.stepMinutes} minutos',
          color: AppColors.calories,
          onPressed: minutes == 0 ? null : () => cubit.add(-WalkingCubit.stepMinutes, day: day),
        ),
        CounterButton(
          icon: CupertinoIcons.plus,
          label: 'Agregar ${WalkingCubit.stepMinutes} minutos',
          color: AppColors.calories,
          filled: true,
          onPressed: future ? null : () => cubit.add(WalkingCubit.stepMinutes, day: day),
        ),
      ],
    );
  }
}
