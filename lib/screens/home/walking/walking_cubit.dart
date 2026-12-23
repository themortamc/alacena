import '../cubit/daily_counter_cubit.dart';

/// Minutos caminados por día.
class WalkingCubit extends DailyCounterCubit {
  WalkingCubit() : super(key: 'alacena_walking_v1', max: maxMinutes);

  /// Lo que suma cada toque de + (igual que `WALK_MIN` en `Widgets.kt`).
  static const stepMinutes = 10;

  /// La rueda es más fina, para poner 25 o 45.
  static const wheelMinutes = 5;
  static const maxMinutes = 600;
}
