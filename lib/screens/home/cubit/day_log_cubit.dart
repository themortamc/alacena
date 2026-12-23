import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../models/models.dart';
import '../data/meal_log_repository.dart';
import '../domain/adaptive_tdee.dart';
import '../domain/repeat_meals.dart';

class DayLogState {
  const DayLogState({
    required this.today,
    required this.selectedDay,
    required this.week,
    this.meals = const [],
    this.weekTotals = const [],
    this.weights = const {},
    this.recentKcal = const {},
    this.repeatable = const [],
    this.loading = true,
  });

  final DateTime today;
  final DateTime selectedDay;

  /// Lunes a domingo de la semana actual.
  final List<DateTime> week;
  final List<MealEntry> meals;

  /// Totales de cada día de [week] (null = sin comidas o día futuro).
  final List<Macros?> weekTotals;

  /// Pesadas por día y kcal registradas de las últimas 4 semanas: alimentan
  /// el gasto real ([AdaptiveTdee]).
  final Map<DateTime, double> weights;
  final Map<DateTime, int> recentKcal;

  /// Comidas para repetir de un toque.
  final List<MealEntry> repeatable;
  final bool loading;

  double? get latestWeight {
    if (weights.isEmpty) return null;
    final last = weights.keys.reduce((a, b) => a.isAfter(b) ? a : b);
    return weights[last];
  }

  /// Peso anotado el día elegido en el selector.
  double? get selectedWeight => weights[selectedDay];

  TdeeEstimate? get tdee => AdaptiveTdee.estimate(weights: weights, intake: recentKcal, today: today);

  Macros get consumed => meals.fold(Macros.zero, (sum, m) => sum + m.macros);

  bool get isToday =>
      selectedDay.year == today.year &&
      selectedDay.month == today.month &&
      selectedDay.day == today.day;

  DayLogState copyWith({
    DateTime? selectedDay,
    List<MealEntry>? meals,
    List<Macros?>? weekTotals,
    Map<DateTime, double>? weights,
    Map<DateTime, int>? recentKcal,
    List<MealEntry>? repeatable,
    bool? loading,
  }) =>
      DayLogState(
        today: today,
        selectedDay: selectedDay ?? this.selectedDay,
        week: week,
        meals: meals ?? this.meals,
        weekTotals: weekTotals ?? this.weekTotals,
        weights: weights ?? this.weights,
        recentKcal: recentKcal ?? this.recentKcal,
        repeatable: repeatable ?? this.repeatable,
        loading: loading ?? this.loading,
      );
}

/// Comidas del día seleccionado en el selector semanal (las metas vienen
/// de ProfileCubit).
class DayLogCubit extends Cubit<DayLogState> {
  DayLogCubit({required this._repository, DateTime Function()? clock})
      : _clock = clock ?? DateTime.now,
        super(_initial((clock ?? DateTime.now)()));

  final MealLogRepository _repository;
  final DateTime Function() _clock;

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

  /// Al volver a la app: si cambió la fecha, pasa al día de hoy.
  Future<void> refreshDay() async {
    final fresh = _initial(_clock());
    if (fresh.today == state.today) return;
    emit(fresh);
    await load();
  }

  Future<void> _loadWeek() async {
    final totals = <Macros?>[];
    for (final d in state.week) {
      final meals = d.isAfter(state.today) ? const <MealEntry>[] : await _repository.mealsFor(d);
      totals.add(meals.isEmpty ? null : meals.fold<Macros>(Macros.zero, (s, m) => s + m.macros));
    }
    final from = state.today.subtract(const Duration(days: AdaptiveTdee.window - 1));
    final recent = await _repository.dailyKcal(from, state.today);
    final weights = await _repository.weights();
    final repeatable = repeatMeals(await _repository.all(), MealType.forTime(_clock()));
    if (!isClosed) {
      emit(state.copyWith(weekTotals: totals, weights: weights, recentKcal: recent, repeatable: repeatable));
    }
  }

  /// Anota el peso de hoy (reemplaza el de hoy si ya había uno).
  /// Anota el peso de [day] (hoy por defecto); uno por día, el nuevo reemplaza.
  Future<void> logWeight(double kg, {DateTime? day}) async {
    await _repository.setWeight(day ?? state.today, kg);
    final weights = await _repository.weights();
    if (!isClosed) emit(state.copyWith(weights: weights));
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

  /// Anota [meal] otra vez, con los mismos valores, en el día elegido.
  Future<void> repeatMeal(MealEntry meal) {
    final now = _clock();
    final d = state.selectedDay;
    final type = MealType.forTime(now);
    return addMeal(MealEntry(
      id: 'repeat_${now.microsecondsSinceEpoch}',
      name: meal.name,
      type: type,
      emoji: type.emoji,
      eatenAt: DateTime(d.year, d.month, d.day, now.hour, now.minute),
      macros: meal.macros,
      detail: meal.detail,
    ));
  }

  Future<void> removeMeal(String id) async {
    // Se quita ya de la lista: el Dismissible no puede seguir en el árbol.
    emit(state.copyWith(meals: [for (final m in state.meals) if (m.id != id) m]));
    await _repository.remove(id);
    await load();
  }
}
