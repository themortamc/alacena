import '../../../models/models.dart';

/// Comidas ya anotadas para repetir de un toque, sin nombres repetidos: primero
/// las que más se comen en este momento del día ([now]), después las más
/// frecuentes y, a igualdad, la última. De cada una vale el registro más nuevo.
List<MealEntry> repeatMeals(Iterable<MealEntry> all, MealType now, {int max = 8}) {
  final byName = <String, List<MealEntry>>{};
  for (final m in all) {
    byName.putIfAbsent(m.name.trim().toLowerCase(), () => []).add(m);
  }
  final ranked = [
    for (final meals in byName.values)
      (
        meal: meals.reduce((a, b) => b.eatenAt.isAfter(a.eatenAt) ? b : a),
        now: meals.where((m) => m.type == now).length,
        total: meals.length,
      ),
  ]..sort((a, b) {
      if (a.now != b.now) return b.now - a.now;
      if (a.total != b.total) return b.total - a.total;
      return b.meal.eatenAt.compareTo(a.meal.eatenAt);
    });
  return [for (final r in ranked.take(max)) r.meal];
}
