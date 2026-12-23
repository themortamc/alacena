import '../cubit/daily_counter_cubit.dart';

/// Agua tomada por día, en ml.
class HydrationCubit extends DailyCounterCubit {
  HydrationCubit() : super(key: 'alacena_hydration_v1', max: 10000);

  static const glassMl = 250;
  static const keepDays = DailyCounterCubit.keepDays;
}
