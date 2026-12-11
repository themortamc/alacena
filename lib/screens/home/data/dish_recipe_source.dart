import '../../../models/models.dart';

/// Resultado de buscar un plato por nombre.
sealed class DishLookup {
  const DishLookup();
}

class DishFound extends DishLookup {
  const DishFound(this.dish);
  final Dish dish;
}

class DishNotFound extends DishLookup {
  const DishNotFound(this.suggestions);
  final List<Dish> suggestions;
}

/// De dónde salen los ingredientes que necesita un plato.
///
/// Hoy: catálogo local (sin conexión). Mañana: una implementación que use
/// `AiOrchestratorService` (lib/services) y caiga al catálogo si falla.
abstract class DishRecipeSource {
  Future<DishLookup> find(String query);
  List<Dish> get catalog;
}

class LocalDishCatalog implements DishRecipeSource {
  const LocalDishCatalog({this.dishes = Mocks.dishCatalog});

  final List<Dish> dishes;

  @override
  List<Dish> get catalog => dishes;

  @override
  Future<DishLookup> find(String query) async {
    final q = IngredientName.normalize(query);
    if (q.isEmpty) return const DishNotFound([]);

    final scored = <(Dish, double)>[];
    for (final dish in dishes) {
      scored.add((dish, _score(q, dish)));
    }
    scored.sort((a, b) => b.$2.compareTo(a.$2));

    final best = scored.first;
    if (best.$2 >= 0.8) return DishFound(best.$1);
    return DishNotFound(
      scored.where((s) => s.$2 > 0.15).take(3).map((s) => s.$1).toList(),
    );
  }

  /// 1.0 = coincidencia exacta; combina igualdad, inclusión, palabras
  /// compartidas y distancia de edición (tolera errores de tipeo).
  static double _score(String q, Dish dish) {
    var best = 0.0;
    for (final name in [dish.name, ...dish.aliases]) {
      final n = IngredientName.normalize(name);
      if (n == q) return 1;
      double s = 0;
      if (n.contains(q) || q.contains(n)) s = 0.85;
      final qt = q.split(' ').map(_stem).toSet();
      final nt = n.split(' ').map(_stem).toSet();
      final shared = qt.intersection(nt).length;
      final tokenScore = shared / (qt.length > nt.length ? qt.length : nt.length);
      final edit = 1 - _levenshtein(q, n) / (q.length > n.length ? q.length : n.length);
      final combined = [s, tokenScore * 0.9, edit].reduce((a, b) => a > b ? a : b);
      if (combined > best) best = combined;
    }
    return best;
  }

  static String _stem(String w) =>
      w.length > 4 && w.endsWith('s') ? w.substring(0, w.length - 1) : w;

  static int _levenshtein(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;
    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 0; i < a.length; i++) {
      final curr = List<int>.filled(b.length + 1, 0);
      curr[0] = i + 1;
      for (var j = 0; j < b.length; j++) {
        final cost = a[i] == b[j] ? 0 : 1;
        curr[j + 1] = [curr[j] + 1, prev[j + 1] + 1, prev[j] + cost]
            .reduce((x, y) => x < y ? x : y);
      }
      prev = curr;
    }
    return prev[b.length];
  }
}
