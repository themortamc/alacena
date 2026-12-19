import '../../../models/models.dart';

/// Resumen de la semana contra la meta diaria. Solo cuenta los días con
/// comidas registradas: un día sin registro no es un día de ayuno.
class WeekSummary {
  WeekSummary(List<Macros?> dayTotals, this.goal)
      : logged = [for (final d in dayTotals) ?d];

  final List<Macros> logged;
  final Macros goal;

  int get daysLogged => logged.length;

  int get avgKcal => daysLogged == 0 ? 0 : (logged.fold(0, (s, d) => s + d.kcal) / daysLogged).round();
  int get avgProtein => daysLogged == 0 ? 0 : (logged.fold(0, (s, d) => s + d.protein) / daysLogged).round();

  /// Días que no pasaron la meta de calorías.
  int get daysInDeficit => logged.where((d) => d.kcal <= goal.kcal).length;

  /// Días que llegaron al 90 % de la proteína (margen por error de estimación).
  int get daysProteinOk => logged.where((d) => d.protein >= goal.protein * 0.9).length;

  /// Promedio menos meta: negativo = por debajo (déficit).
  int get kcalVsGoal => avgKcal - goal.kcal;
}
