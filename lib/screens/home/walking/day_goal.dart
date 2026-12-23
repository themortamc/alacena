import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/models.dart';
import '../cubit/day_log_cubit.dart';
import '../cubit/profile_cubit.dart';
import '../domain/calorie_calculator.dart';
import 'walking_cubit.dart';

/// kcal que suma lo caminado en [day]; el widget se actualiza si cambia.
int watchWalkedKcal(BuildContext context, DateTime day) {
  final kg = context.select((DayLogCubit c) => c.state.latestWeight);
  return CalorieCalculator.walkingKcal(context.select((WalkingCubit c) => c.on(day)), kg);
}

/// Meta de [day]: la del perfil más lo caminado ese día.
Macros watchDayGoal(BuildContext context, DateTime day) =>
    context.select((ProfileCubit c) => c.state.settings.goals).plusCarbs(watchWalkedKcal(context, day));
