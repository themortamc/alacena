import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/models.dart';
import '../data/meal_log_repository.dart';

class DayLogState {
  const DayLogState({
    required this.today,
    required this.selectedDay,
    required this.week,
    this.meals = const [],
    this.weekTotals = const [],
    this.loading = true,
  });

  final DateTime today;
  final DateTime selectedDay;

  /// Lunes a domingo de la semana actual.
  final List<DateTime> week;
  final List<MealEntry> meals;

  /// Totales de cada día de [week] (null = sin comidas o día futuro).
  final List<Macros?> weekTotals;
  final bool loading;

  Macros get consumed => meals.fold(Macros.zero, (sum, m) => sum + m.macros);

  bool get isToday =>
      selectedDay.year == today.year &&
      selectedDay.month == today.month &&
      selectedDay.day == today.day;

  DayLogState copyWith({
    DateTime? selectedDay,
    List<MealEntry>? meals,
    List<Macros?>? weekTotals,
    bool? loading,
  }) =>
      DayLogState(
        today: today,
        selectedDay: selectedDay ?? this.selectedDay,
        week: week,
        meals: meals ?? this.meals,
        weekTotals: weekTotals ?? this.weekTotals,
        loading: loading ?? this.loading,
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

  Future<void> load() async {
    await selectDay(state.selectedDay);
    await _loadWeek();
  }

  Future<void> _loadWeek() async {
    final totals = <Macros?>[];
    for (final d in state.week) {
      final meals = d.isAfter(state.today) ? const <MealEntry>[] : await _repository.mealsFor(d);
      totals.add(meals.isEmpty ? null : meals.fold<Macros>(Macros.zero, (s, m) => s + m.macros));
    }
    if (!isClosed) emit(state.copyWith(weekTotals: totals));
  }

  Future<void> selectDay(DateTime day) async {
    emit(state.copyWith(selectedDay: day, loading: true));
    final meals = await _repository.mealsFor(day);
    if (isClosed || state.selectedDay != day) return;
    emit(state.copyWith(meals: meals, loading: false));
  }

  /// Registra una comida y, si cae en el día que se está viendo, la muestra.
  Future<void> addMeal(MealEntry entry) async {
    await _repository.add(entry);
    await load();
  }

  Future<void> removeMeal(String id) async {
    // Se quita ya de la lista: el Dismissible no puede seguir en el árbol.
    emit(state.copyWith(meals: [for (final m in state.meals) if (m.id != id) m]));
    await _repository.remove(id);
    await load();
  }
}
