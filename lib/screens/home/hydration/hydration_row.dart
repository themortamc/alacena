import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../cubit/day_log_cubit.dart';
import 'hydration_cubit.dart';
import 'hydration_goal.dart';

/// Agua del día elegido contra la meta: +/- de un vaso, o tocar para elegir.
class HydrationRow extends StatelessWidget {
  const HydrationRow({super.key});

  static String _glasses(int ml) {
    final n = (ml / HydrationCubit.glassMl).toStringAsFixed(ml % HydrationCubit.glassMl == 0 ? 0 : 1);
    return '$n ${n == '1' ? 'vaso' : 'vasos'}';
  }

  Future<void> _pick(BuildContext context, DateTime day, int ml) async {
    const glass = HydrationCubit.glassMl;
    final cubit = context.read<HydrationCubit>();
    final v = await showWheels(context, 'Agua', [
      (count: 41, initial: (ml / glass).round().clamp(0, 40), label: (i) => '${_glasses(i * glass)} · ${i * glass} ml'),
    ]);
    if (v != null) await cubit.add(v.single * glass - ml, day: day);
  }

  @override
  Widget build(BuildContext context) {
    final goal = context.select((DayLogCubit c) => HydrationGoal.forWeight(c.state.latestWeight));
    // El día elegido en el selector: se puede corregir el agua de días pasados.
    final day = context.select((DayLogCubit c) => c.state.selectedDay);
    final future = context.select((DayLogCubit c) => c.state.selectedDay.isAfter(c.state.today));
    final cubit = context.read<HydrationCubit>();
    final ml = context.select((HydrationCubit c) => c.on(day));

    return DayRow(
      key: const Key('pick-water'),
      icon: CupertinoIcons.drop_fill,
      color: AppColors.water,
      title: 'Hidratación',
      subtitle: ml >= goal ? 'Meta cumplida · $ml ml' : '${_glasses(ml)} · $ml de $goal ml',
      onTap: future ? null : () => _pick(context, day, ml),
      buttons: [
        CounterButton(
          icon: CupertinoIcons.minus,
          label: 'Quitar un vaso',
          color: AppColors.water,
          onPressed: ml == 0 ? null : () => cubit.add(-HydrationCubit.glassMl, day: day),
        ),
        CounterButton(
          icon: CupertinoIcons.plus,
          label: 'Agregar un vaso de ${HydrationCubit.glassMl} ml',
          color: AppColors.waterButton,
          filled: true,
          onPressed: future ? null : () => cubit.add(HydrationCubit.glassMl, day: day),
        ),
      ],
    );
  }
}
