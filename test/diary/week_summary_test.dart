import 'package:alacena/models/models.dart';
import 'package:alacena/screens/home/cubit/day_log_cubit.dart';
import 'package:alacena/screens/home/data/meal_log_repository.dart';
import 'package:alacena/screens/home/domain/week_summary.dart';
import 'package:flutter_test/flutter_test.dart';

Macros k(int kcal, int protein) => Macros(kcal: kcal, protein: protein, carbs: 0, fat: 0);

void main() {
  const goal = Macros(kcal: 2000, protein: 150, carbs: 200, fat: 60);

  test('promedia solo los días registrados', () {
    final w = WeekSummary([k(1800, 150), null, k(2200, 100), null, null, null, null], goal);
    expect(w.daysLogged, 2);
    expect(w.avgKcal, 2000);
    expect(w.avgProtein, 125);
    expect(w.daysInDeficit, 1);
    expect(w.daysProteinOk, 1);
    expect(w.kcalVsGoal, 0);
  });

  test('la actividad agranda la meta de ese día', () {
    final w = WeekSummary([k(2050, 150), null, k(2050, 150)], goal, active: [60, 500, 0]);
    expect(w.daysInDeficit, 1); // solo el día que se movió
    expect(w.kcalVsGoal, 20); // 2050 − 2000 − 30 de promedio
  });

  test('semana vacía no divide por cero', () {
    final w = WeekSummary(List.filled(7, null), goal);
    expect(w.avgKcal, 0);
    expect(w.daysLogged, 0);
  });

  test('proteína al 90 % cuenta como cumplida', () {
    expect(WeekSummary([k(1500, 135)], goal).daysProteinOk, 1);
    expect(WeekSummary([k(1500, 134)], goal).daysProteinOk, 0);
  });

  test('DayLogCubit arma los totales por día de la semana', () async {
    final now = DateTime(2026, 12, 17, 12); // jueves
    final repo = MockMealLogRepository();
    final cubit = DayLogCubit(repository: repo, clock: () => now);
    MealEntry m(String id, DateTime at, int kcal) => MealEntry(
        id: id, name: id, type: MealType.lunch, emoji: '🍽️', eatenAt: at,
        macros: Macros(kcal: kcal, protein: 30, carbs: 0, fat: 0));
    await repo.add(m('lun', DateTime(2026, 12, 14, 13), 1900));
    await cubit.addMeal(m('jue1', now, 700));
    await cubit.addMeal(m('jue2', now, 800));

    final t = cubit.state.weekTotals;
    expect(t, hasLength(7));
    expect(t[0]?.kcal, 1900); // lunes
    expect(t[1], isNull);
    expect(t[3]?.kcal, 1500); // jueves
    expect(t[4], isNull); // viernes: futuro

    await cubit.removeMeal('jue1');
    expect(cubit.state.weekTotals[3]?.kcal, 800);
    await cubit.close();
  });
}
