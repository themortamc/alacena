import '../../../models/models.dart';

/// Reglas de dieta e ingredientes evitados.
abstract final class DietRules {
  static const _fish = [
    'pescado', 'salmón', 'salmon', 'atún', 'atun', 'merluza', 'camarón', 'camaron',
    'langostino', 'sardina', 'trucha', 'bacalao', 'marisco', 'calamar', 'pulpo',
  ];
  static const _glutenFreeGrains = ['arroz', 'maíz', 'maiz', 'quinoa', 'polenta'];

  static bool _has(String name, List<String> words) {
    final n = name.toLowerCase();
    return words.any(n.contains);
  }

  /// true si un ingrediente es apto para la dieta. Los que no están en el
  /// catálogo se aceptan (no sabemos qué son).
  // shortcut: clasifica por categoría + palabras clave, no por composición real; mejorar con datos nutricionales.
  static bool allowsIngredient(String name, DietType diet) {
    final category = Mocks.findInCatalog(name)?.category;
    if (category == null) return true;
    switch (diet) {
      case DietType.omnivore:
        return true;
      case DietType.vegetarian:
        return category != PantryCategory.proteins;
      case DietType.vegan:
        return category != PantryCategory.proteins && category != PantryCategory.dairy;
      case DietType.pescatarian:
        return category != PantryCategory.proteins || _has(name, _fish);
      case DietType.carnivore:
        return category != PantryCategory.vegetables &&
            category != PantryCategory.fruits &&
            category != PantryCategory.grains;
      case DietType.keto:
        return category != PantryCategory.grains && category != PantryCategory.fruits;
      case DietType.paleo:
        return category != PantryCategory.grains &&
            (category != PantryCategory.dairy || _has(name, ['huevo']));
      case DietType.glutenFree:
        return category != PantryCategory.grains || _has(name, _glutenFreeGrains);
    }
  }

  /// true si el plato es apto para la dieta (se ignoran los opcionales,
  /// porque se pueden omitir).
  static bool allows(Dish dish, DietType diet) {
    if (diet == DietType.omnivore) return true;
    return dish.requirements
        .where((r) => !r.optional)
        .every((r) => allowsIngredient(r.name, diet));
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
