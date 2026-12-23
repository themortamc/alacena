import '../cubit/daily_counter_cubit.dart';

/// Minutos caminados por día.
class WalkingCubit extends DailyCounterCubit {
  WalkingCubit() : super(key: 'alacena_walking_v1', max: maxMinutes);

  static const stepMinutes = 5;
  static const maxMinutes = 600;
}
