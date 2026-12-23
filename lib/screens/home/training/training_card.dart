import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' show Icons;

import '../../../theme/app_theme.dart';
import '../../../widgets/widgets.dart';
import '../cubit/daily_counter_cubit.dart';
import '../cubit/day_log_cubit.dart';
import '../diary/day_goal.dart';
import 'training_cubit.dart';

typedef _Session = ({int strength, int cardio});

/// El entreno del día elegido: un toque en + repite la última sesión y tocar la
/// tarjeta deja elegir los minutos. El día que se falta no se anota nada.
class TrainingCard extends StatelessWidget {
  const TrainingCard({super.key});

  static const _step = 5;

  static String _label(_Session s) => [
        if (s.strength > 0) 'Fuerza ${s.strength} min',
        if (s.cardio > 0) 'Cardio ${s.cardio} min',
      ].join(' · ');

  /// La sesión más reciente que no sea la de [day].
  static _Session? _last(DateTime today, DateTime day, int Function(DateTime) strength, int Function(DateTime) cardio) {
    for (var i = 0; i < DailyCounterCubit.keepDays; i++) {
      final d = DateTime(today.year, today.month, today.day - i);
      if (d != day && strength(d) + cardio(d) > 0) return (strength: strength(d), cardio: cardio(d));
    }
    return null;
  }

  Future<void> _set(BuildContext context, DateTime day, _Session s) async {
    final strength = context.read<StrengthCubit>();
    final cardio = context.read<CardioCubit>();
    await Future.wait([
      strength.add(s.strength - strength.on(day), day: day),
      cardio.add(s.cardio - cardio.on(day), day: day),
    ]);
  }

  Future<void> _pick(BuildContext context, DateTime day, _Session initial) async {
    String label(String name, int i) => i == 0 ? 'Sin ${name.toLowerCase()}' : '$name ${i * _step}′';
    final v = await showWheels(context, 'Entreno', [
      (count: StrengthCubit.maxMinutes ~/ _step + 1, initial: initial.strength ~/ _step, label: (i) => label('Fuerza', i)),
      (count: StrengthCubit.maxMinutes ~/ _step + 1, initial: initial.cardio ~/ _step, label: (i) => label('Cardio', i)),
    ]);
    if (v != null && context.mounted) await _set(context, day, (strength: v[0] * _step, cardio: v[1] * _step));
  }

  @override
  Widget build(BuildContext context) {
    final (day, today) = context.select((DayLogCubit c) => (c.state.selectedDay, c.state.today));
    final future = day.isAfter(today);
    final strength = context.watch<StrengthCubit>();
    final cardio = context.watch<CardioCubit>();
    final _Session now = (strength: strength.on(day), cardio: cardio.on(day));
    final done = now.strength + now.cardio > 0;
    final last = _last(today, day, strength.on, cardio.on);
    final kcal = watchTrainedKcal(context, day);
    void pick() => _pick(context, day, done ? now : last ?? (strength: 60, cardio: 0));

    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: !future,
              child: Pressable(
                key: const Key('pick-training'),
                onTap: future ? null : pick,
                pressedScale: 0.98,
                child: Row(
                  children: [
                    IconTile(icon: Icons.fitness_center, color: AppColors.calories),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(done ? _label(now) : 'Entreno', style: AppType.label.copyWith(fontSize: 16)),
                          const SizedBox(height: 2),
                          Text(
                            done
                                ? (kcal == 0 ? 'Toca para cambiar los minutos' : '+$kcal kcal a tu meta')
                                : last == null
                                    ? 'Anótalo solo los días que vas'
                                    : 'Toca + para repetir: ${_label(last)}',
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
            icon: done ? CupertinoIcons.minus : CupertinoIcons.plus,
            label: done ? 'Quitar entreno' : 'Anotar entreno',
            color: AppColors.calories,
            filled: !done,
            onPressed: future
                ? null
                : done
                    ? () => _set(context, day, (strength: 0, cardio: 0))
                    : last == null
                        ? pick
                        : () => _set(context, day, last),
          ),
        ],
      ),
    );
  }
}
