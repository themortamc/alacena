import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/models.dart';
import '../cubit/day_log_cubit.dart';
import '../cubit/profile_cubit.dart';
import '../domain/calorie_calculator.dart';
import '../training/training_cubit.dart';
import '../walking/walking_cubit.dart';

// Lo que suma cada día según lo anotado en el Diario; el widget que llama se
// actualiza si cambia.

int watchWalkedKcal(BuildContext context, DateTime day) {
  final kg = context.select((DayLogCubit c) => c.state.latestWeight);
  final minutes = context.select((WalkingCubit c) => c.on(day));
  return CalorieCalculator.activityKcal(minutes, kg, CalorieCalculator.walkingPerKgHour);
}

int watchTrainedKcal(BuildContext context, DateTime day) {
  final kg = context.select((DayLogCubit c) => c.state.latestWeight);
  final strength = context.select((StrengthCubit c) => c.on(day));
  final cardio = context.select((CardioCubit c) => c.on(day));
  return CalorieCalculator.activityKcal(strength, kg, CalorieCalculator.strengthPerKgHour) +
      CalorieCalculator.activityKcal(cardio, kg, CalorieCalculator.cardioPerKgHour);
}

/// Caminata y entreno juntos.
int watchActiveKcal(BuildContext context, DateTime day) =>
    watchWalkedKcal(context, day) + watchTrainedKcal(context, day);

/// Meta de [day]: la del perfil más la actividad de ese día.
Macros watchDayGoal(BuildContext context, DateTime day) =>
    context.select((ProfileCubit c) => c.state.settings.goals).plusCarbs(watchActiveKcal(context, day));
