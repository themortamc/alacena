import '../../../models/models.dart';

/// Resumen de la semana contra la meta diaria. Solo cuenta los días con
/// comidas registradas: un día sin registro no es un día de ayuno.
class WeekSummary {
  /// [walked]: kcal caminadas cada día de [dayTotals], que agrandan su meta.
  WeekSummary(List<Macros?> dayTotals, this.goal, {List<int>? walked})
      : logged = [for (final d in dayTotals) ?d],
        _walked = [
          for (var i = 0; i < dayTotals.length; i++)
            if (dayTotals[i] != null) walked?[i] ?? 0,
        ];

  final List<Macros> logged;
  final Macros goal;
  final List<int> _walked;

  int get daysLogged => logged.length;

  int get avgKcal => daysLogged == 0 ? 0 : (logged.fold(0, (s, d) => s + d.kcal) / daysLogged).round();
  int get avgProtein => daysLogged == 0 ? 0 : (logged.fold(0, (s, d) => s + d.protein) / daysLogged).round();

  /// Días que no pasaron la meta de calorías.
  int get daysInDeficit =>
      [for (var i = 0; i < daysLogged; i++) logged[i].kcal <= goal.kcal + _walked[i]].where((ok) => ok).length;

  /// Días que llegaron al 90 % de la proteína (margen por error de estimación).
  int get daysProteinOk => logged.where((d) => d.protein >= goal.protein * 0.9).length;

  /// Promedio menos meta: negativo = por debajo (déficit).
  int get kcalVsGoal {
    final walked = daysLogged == 0 ? 0 : (_walked.fold(0, (s, k) => s + k) / daysLogged).round();
    return avgKcal - goal.kcal - walked;
  }
}
