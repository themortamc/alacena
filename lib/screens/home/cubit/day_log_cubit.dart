import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/models.dart';
import '../data/meal_log_repository.dart';

class DayLogState {
  const DayLogState({
    required this.today,
    required this.selectedDay,
    required this.week,
    this.meals = const [],
    this.loading = true,
    this.includeDemo = ProfileSettings.demoDataDefault,
  });

  final DateTime today;
  final DateTime selectedDay;

  /// Lunes a domingo de la semana actual.
  final List<DateTime> week;
  final List<MealEntry> meals;
  final bool loading;
  final bool includeDemo;

  Macros get consumed => meals.fold(Macros.zero, (sum, m) => sum + m.macros);

  bool get isToday =>
      selectedDay.year == today.year &&
      selectedDay.month == today.month &&
      selectedDay.day == today.day;

  DayLogState copyWith({
    DateTime? selectedDay,
    List<MealEntry>? meals,
    bool? loading,
    bool? includeDemo,
  }) =>
      DayLogState(
        today: today,
        selectedDay: selectedDay ?? this.selectedDay,
        week: week,
        meals: meals ?? this.meals,
        loading: loading ?? this.loading,
        includeDemo: includeDemo ?? this.includeDemo,
      );
}

/// Comidas del día seleccionado en el selector semanal (las metas vienen
/// de ProfileCubit).
class DayLogCubit extends Cubit<DayLogState> {
  DayLogCubit({required this._repository, DateTime Function()? clock})
      : super(_initial((clock ?? DateTime.now)()));

  final MealLogRepository _repository;

  static DayLogState _initial(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return DayLogState(
      today: today,
      selectedDay: today,
      week: [for (var i = 0; i < 7; i++) monday.add(Duration(days: i))],
    );
  }

  Future<void> load() => selectDay(state.selectedDay);

  /// Activa/desactiva las comidas de ejemplo y recarga el día.
  Future<void> setDemoEnabled(bool enabled) async {
    if (enabled == state.includeDemo && !state.loading) return;
    emit(state.copyWith(includeDemo: enabled));
    await selectDay(state.selectedDay);
  }

  Future<void> selectDay(DateTime day) async {
    emit(state.copyWith(selectedDay: day, loading: true));
    final meals = await _repository.mealsFor(day, includeDemo: state.includeDemo);
    if (isClosed || state.selectedDay != day) return;
    emit(state.copyWith(meals: meals, loading: false));
  }

  /// Registra una comida y, si cae en el día que se está viendo, la muestra.
  Future<void> addMeal(MealEntry entry) async {
    await _repository.add(entry);
    await selectDay(state.selectedDay);
  }

  Future<void> removeMeal(String id) async {
    await _repository.remove(id);
    await selectDay(state.selectedDay);
  }
}
