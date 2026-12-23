import '../cubit/daily_counter_cubit.dart';

/// Minutos de fuerza por día.
class StrengthCubit extends DailyCounterCubit {
  StrengthCubit() : super(key: 'alacena_strength_v1', max: maxMinutes);

  static const maxMinutes = 300;
}

/// Minutos de cardio o deporte por día.
class CardioCubit extends DailyCounterCubit {
  CardioCubit() : super(key: 'alacena_cardio_v1', max: StrengthCubit.maxMinutes);
}
