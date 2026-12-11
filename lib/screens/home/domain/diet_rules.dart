import '../../../models/models.dart';

/// Reglas de dieta e ingredientes evitados.
abstract final class DietRules {
  /// true si el plato es apto para la dieta (se ignoran los opcionales,
  /// porque se pueden omitir).
  static bool allows(Dish dish, DietType diet) {
    if (diet == DietType.omnivore) return true;
    for (final r in dish.requirements.where((r) => !r.optional)) {
      final category = Mocks.findInCatalog(r.name)?.category;
      if (category == PantryCategory.proteins) return false;
      if (diet == DietType.vegan && category == PantryCategory.dairy) return false;
    }
    return true;
  }

  /// Ingredientes obligatorios del plato que el usuario evita.
  static List<String> conflicts(Dish dish, List<String> excluded) {
    if (excluded.isEmpty) return const [];
    return [
      for (final r in dish.requirements.where((r) => !r.optional))
        if (excluded.any((e) => IngredientName.sameIngredient(e, r.name))) r.name,
    ];
  }

  /// Platos aptos para el perfil (dieta + sin ingredientes evitados).
  static List<Dish> filter(List<Dish> dishes, ProfileSettings profile) => dishes
      .where((d) =>
          allows(d, profile.diet) &&
          conflicts(d, profile.excludedIngredients).isEmpty)
      .toList();
}
