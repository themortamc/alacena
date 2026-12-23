import 'catalog_ingredient.dart';
import 'dish.dart';
import 'ingredient_name.dart';
import 'measure_unit.dart';
import 'nutrition.dart';
import 'pantry_category.dart';
import 'pantry_item.dart';

/// Datos de ejemplo para que la app funcione sin IA ni internet.
abstract final class Mocks {
  // ---------------------------------------------------------------------------
  // Catálogo de chips tocables
  // ---------------------------------------------------------------------------
  static const List<CatalogIngredient> ingredientCatalog = [
    // Verduras
    CatalogIngredient(name: 'Tomate', category: PantryCategory.vegetables, emoji: '🍅', defaultQuantity: 4, shelfLifeDays: 7),
    CatalogIngredient(name: 'Cebolla', category: PantryCategory.vegetables, emoji: '🧅', defaultQuantity: 3, shelfLifeDays: 21),
    CatalogIngredient(name: 'Ajo', category: PantryCategory.vegetables, emoji: '🧄', defaultQuantity: 1, shelfLifeDays: 30),
    CatalogIngredient(name: 'Papa', category: PantryCategory.vegetables, emoji: '🥔', defaultQuantity: 1, defaultUnit: MeasureUnit.kilogram, shelfLifeDays: 30),
    CatalogIngredient(name: 'Zanahoria', category: PantryCategory.vegetables, emoji: '🥕', defaultQuantity: 3, shelfLifeDays: 14),
    CatalogIngredient(name: 'Lechuga', category: PantryCategory.vegetables, emoji: '🥬', shelfLifeDays: 5),
    CatalogIngredient(name: 'Espinaca', category: PantryCategory.vegetables, emoji: '🥬', defaultQuantity: 250, defaultUnit: MeasureUnit.gram, shelfLifeDays: 5),
    CatalogIngredient(name: 'Albahaca', category: PantryCategory.vegetables, emoji: '🌿', defaultQuantity: 1, defaultUnit: MeasureUnit.pack, shelfLifeDays: 5),
    CatalogIngredient(name: 'Pimiento', category: PantryCategory.vegetables, emoji: '🫑', defaultQuantity: 2, shelfLifeDays: 10),
    CatalogIngredient(name: 'Ají amarillo', category: PantryCategory.vegetables, emoji: '🌶️', defaultQuantity: 3, shelfLifeDays: 14),
    CatalogIngredient(name: 'Palta', category: PantryCategory.vegetables, emoji: '🥑', defaultQuantity: 2, shelfLifeDays: 4),
    CatalogIngredient(name: 'Choclo', category: PantryCategory.vegetables, emoji: '🌽', defaultQuantity: 2, shelfLifeDays: 5),
    CatalogIngredient(name: 'Arveja', category: PantryCategory.vegetables, emoji: '🫛', defaultQuantity: 250, defaultUnit: MeasureUnit.gram, shelfLifeDays: 5),
    CatalogIngredient(name: 'Culantro', category: PantryCategory.vegetables, emoji: '🌿', defaultQuantity: 1, defaultUnit: MeasureUnit.pack, shelfLifeDays: 5),
    // Frutas
    CatalogIngredient(name: 'Limón', category: PantryCategory.fruits, emoji: '🍋', defaultQuantity: 6, shelfLifeDays: 14),
    CatalogIngredient(name: 'Plátano', category: PantryCategory.fruits, emoji: '🍌', defaultQuantity: 6, shelfLifeDays: 6),
    CatalogIngredient(name: 'Manzana', category: PantryCategory.fruits, emoji: '🍎', defaultQuantity: 4, shelfLifeDays: 20),
    CatalogIngredient(name: 'Fresa', category: PantryCategory.fruits, emoji: '🍓', defaultQuantity: 250, defaultUnit: MeasureUnit.gram, shelfLifeDays: 4),
    // Proteínas
    CatalogIngredient(name: 'Pollo', category: PantryCategory.proteins, emoji: '🍗', defaultQuantity: 1, defaultUnit: MeasureUnit.kilogram, shelfLifeDays: 3),
    CatalogIngredient(name: 'Carne de res', category: PantryCategory.proteins, emoji: '🥩', defaultQuantity: 500, defaultUnit: MeasureUnit.gram, shelfLifeDays: 3),
    CatalogIngredient(name: 'Carne molida', category: PantryCategory.proteins, emoji: '🥩', defaultQuantity: 500, defaultUnit: MeasureUnit.gram, shelfLifeDays: 2),
    CatalogIngredient(name: 'Pescado', category: PantryCategory.proteins, emoji: '🐟', defaultQuantity: 500, defaultUnit: MeasureUnit.gram, shelfLifeDays: 2),
    CatalogIngredient(name: 'Atún en lata', category: PantryCategory.proteins, emoji: '🥫', defaultQuantity: 2, shelfLifeDays: 365),
    // Lácteos y huevos
    CatalogIngredient(name: 'Huevo', category: PantryCategory.dairy, emoji: '🥚', defaultQuantity: 12, shelfLifeDays: 21),
    CatalogIngredient(name: 'Leche', category: PantryCategory.dairy, emoji: '🥛', defaultQuantity: 1, defaultUnit: MeasureUnit.liter, shelfLifeDays: 7),
    CatalogIngredient(name: 'Leche evaporada', category: PantryCategory.dairy, emoji: '🥫', defaultQuantity: 2, shelfLifeDays: 180),
    CatalogIngredient(name: 'Queso', category: PantryCategory.dairy, emoji: '🧀', defaultQuantity: 250, defaultUnit: MeasureUnit.gram, shelfLifeDays: 10),
    CatalogIngredient(name: 'Queso parmesano', category: PantryCategory.dairy, emoji: '🧀', defaultQuantity: 100, defaultUnit: MeasureUnit.gram, shelfLifeDays: 30),
    CatalogIngredient(name: 'Mantequilla', category: PantryCategory.dairy, emoji: '🧈', defaultQuantity: 200, defaultUnit: MeasureUnit.gram, shelfLifeDays: 30),
    CatalogIngredient(name: 'Yogur', category: PantryCategory.dairy, emoji: '🥣', defaultQuantity: 1, defaultUnit: MeasureUnit.liter, shelfLifeDays: 10),
    // Granos y pastas
    CatalogIngredient(name: 'Arroz', category: PantryCategory.grains, emoji: '🍚', defaultQuantity: 1, defaultUnit: MeasureUnit.kilogram, shelfLifeDays: 365),
    CatalogIngredient(name: 'Tallarín', category: PantryCategory.grains, emoji: '🍝', defaultQuantity: 500, defaultUnit: MeasureUnit.gram, shelfLifeDays: 365),
    CatalogIngredient(name: 'Pan', category: PantryCategory.grains, emoji: '🍞', defaultQuantity: 6, shelfLifeDays: 3),
    CatalogIngredient(name: 'Avena', category: PantryCategory.grains, emoji: '🥣', defaultQuantity: 500, defaultUnit: MeasureUnit.gram, shelfLifeDays: 180),
    CatalogIngredient(name: 'Lentejas', category: PantryCategory.grains, emoji: '🫘', defaultQuantity: 500, defaultUnit: MeasureUnit.gram, shelfLifeDays: 365),
    CatalogIngredient(name: 'Harina', category: PantryCategory.grains, emoji: '🌾', defaultQuantity: 1, defaultUnit: MeasureUnit.kilogram, shelfLifeDays: 180),
    // Despensa
    CatalogIngredient(name: 'Aceite', category: PantryCategory.pantry, emoji: '🫒', defaultQuantity: 1, defaultUnit: MeasureUnit.liter, shelfLifeDays: 365),
    CatalogIngredient(name: 'Azúcar', category: PantryCategory.pantry, emoji: '🍬', defaultQuantity: 1, defaultUnit: MeasureUnit.kilogram, shelfLifeDays: 365),
    CatalogIngredient(name: 'Galletas de soda', category: PantryCategory.pantry, emoji: '🍪', defaultQuantity: 1, defaultUnit: MeasureUnit.pack, shelfLifeDays: 120),
    CatalogIngredient(name: 'Salsa de tomate', category: PantryCategory.pantry, emoji: '🥫', defaultQuantity: 1, shelfLifeDays: 365),
    // Condimentos
    CatalogIngredient(name: 'Sal', category: PantryCategory.condiments, emoji: '🧂', defaultQuantity: 1, defaultUnit: MeasureUnit.kilogram, shelfLifeDays: 999),
    CatalogIngredient(name: 'Pimienta', category: PantryCategory.condiments, emoji: '🧂', defaultQuantity: 1, defaultUnit: MeasureUnit.pack, shelfLifeDays: 365),
    CatalogIngredient(name: 'Comino', category: PantryCategory.condiments, emoji: '🧂', defaultQuantity: 1, defaultUnit: MeasureUnit.pack, shelfLifeDays: 365),
    CatalogIngredient(name: 'Sillao', category: PantryCategory.condiments, emoji: '🍶', defaultQuantity: 1, shelfLifeDays: 365),
    CatalogIngredient(name: 'Vinagre', category: PantryCategory.condiments, emoji: '🍶', defaultQuantity: 1, shelfLifeDays: 365),
    // Bebidas / congelados
    CatalogIngredient(name: 'Café', category: PantryCategory.drinks, emoji: '☕', defaultQuantity: 1, defaultUnit: MeasureUnit.pack, shelfLifeDays: 180),
    CatalogIngredient(name: 'Verduras congeladas', category: PantryCategory.frozen, emoji: '🧊', defaultQuantity: 1, defaultUnit: MeasureUnit.pack, shelfLifeDays: 180),
  ];

  /// Busca en el catálogo por nombre (tolerante a tildes/plurales/sinónimos).
  static CatalogIngredient? findInCatalog(String name) {
    for (final c in ingredientCatalog) {
      if (IngredientName.sameIngredient(c.name, name)) return c;
    }
    return null;
  }

  // ---------------------------------------------------------------------------
  // Catálogo de platos (sin conexión)
  // ---------------------------------------------------------------------------
  static const List<Dish> dishCatalog = [
    Dish(
      name: 'Tallarines verdes',
      emoji: '🍝',
      servings: 4,
      minutes: 35,
      aliases: ['tallarin verde', 'pesto peruano'],
      nutritionPerServing: Macros(kcal: 610, protein: 22, carbs: 78, fat: 24),
      requirements: [
        DishRequirement(name: 'Tallarín', quantity: 500, unit: MeasureUnit.gram),
        DishRequirement(name: 'Albahaca', quantity: 1, unit: MeasureUnit.pack),
        DishRequirement(name: 'Espinaca', quantity: 200, unit: MeasureUnit.gram),
        DishRequirement(name: 'Queso', quantity: 150, unit: MeasureUnit.gram),
        DishRequirement(name: 'Leche evaporada', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Galletas de soda', quantity: 1, unit: MeasureUnit.pack, optional: true),
        DishRequirement(name: 'Ajo', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Aceite', quantity: 50, unit: MeasureUnit.milliliter),
      ],
    ),
    Dish(
      name: 'Arroz con pollo',
      emoji: '🍛',
      servings: 4,
      minutes: 60,
      nutritionPerServing: Macros(kcal: 640, protein: 38, carbs: 72, fat: 20),
      requirements: [
        DishRequirement(name: 'Arroz', quantity: 500, unit: MeasureUnit.gram),
        DishRequirement(name: 'Pollo', quantity: 1, unit: MeasureUnit.kilogram),
        DishRequirement(name: 'Culantro', quantity: 1, unit: MeasureUnit.pack),
        DishRequirement(name: 'Arveja', quantity: 150, unit: MeasureUnit.gram),
        DishRequirement(name: 'Zanahoria', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Pimiento', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Cebolla', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Ajo', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Choclo', quantity: 1, unit: MeasureUnit.unit, optional: true),
      ],
    ),
    Dish(
      name: 'Lomo saltado',
      emoji: '🥩',
      servings: 2,
      minutes: 30,
      nutritionPerServing: Macros(kcal: 720, protein: 42, carbs: 64, fat: 30),
      requirements: [
        DishRequirement(name: 'Carne de res', quantity: 400, unit: MeasureUnit.gram),
        DishRequirement(name: 'Tomate', quantity: 2, unit: MeasureUnit.unit),
        DishRequirement(name: 'Cebolla', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Papa', quantity: 500, unit: MeasureUnit.gram),
        DishRequirement(name: 'Sillao', quantity: 30, unit: MeasureUnit.milliliter),
        DishRequirement(name: 'Vinagre', quantity: 15, unit: MeasureUnit.milliliter),
        DishRequirement(name: 'Ají amarillo', quantity: 1, unit: MeasureUnit.unit, optional: true),
        DishRequirement(name: 'Arroz', quantity: 250, unit: MeasureUnit.gram),
        DishRequirement(name: 'Aceite', quantity: 60, unit: MeasureUnit.milliliter),
      ],
    ),
    Dish(
      name: 'Ají de gallina',
      emoji: '🍲',
      servings: 4,
      minutes: 50,
      nutritionPerServing: Macros(kcal: 580, protein: 34, carbs: 45, fat: 28),
      requirements: [
        DishRequirement(name: 'Pollo', quantity: 800, unit: MeasureUnit.gram),
        DishRequirement(name: 'Ají amarillo', quantity: 4, unit: MeasureUnit.unit),
        DishRequirement(name: 'Pan', quantity: 4, unit: MeasureUnit.unit),
        DishRequirement(name: 'Leche evaporada', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Cebolla', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Ajo', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Queso parmesano', quantity: 50, unit: MeasureUnit.gram, optional: true),
        DishRequirement(name: 'Arroz', quantity: 400, unit: MeasureUnit.gram),
        DishRequirement(name: 'Huevo', quantity: 2, unit: MeasureUnit.unit, optional: true),
      ],
    ),
    Dish(
      name: 'Tortilla de verduras',
      emoji: '🍳',
      servings: 2,
      minutes: 15,
      aliases: ['omelette', 'omelet', 'tortilla'],
      nutritionPerServing: Macros(kcal: 320, protein: 20, carbs: 10, fat: 22),
      requirements: [
        DishRequirement(name: 'Huevo', quantity: 4, unit: MeasureUnit.unit),
        DishRequirement(name: 'Espinaca', quantity: 100, unit: MeasureUnit.gram),
        DishRequirement(name: 'Tomate', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Cebolla', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Queso', quantity: 50, unit: MeasureUnit.gram, optional: true),
        DishRequirement(name: 'Sal', quantity: 5, unit: MeasureUnit.gram),
      ],
    ),
    Dish(
      name: 'Papa a la huancaína',
      emoji: '🥔',
      servings: 4,
      minutes: 30,
      aliases: ['huancaina'],
      nutritionPerServing: Macros(kcal: 450, protein: 14, carbs: 48, fat: 22),
      requirements: [
        DishRequirement(name: 'Papa', quantity: 1, unit: MeasureUnit.kilogram),
        DishRequirement(name: 'Ají amarillo', quantity: 4, unit: MeasureUnit.unit),
        DishRequirement(name: 'Queso', quantity: 250, unit: MeasureUnit.gram),
        DishRequirement(name: 'Leche evaporada', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Galletas de soda', quantity: 1, unit: MeasureUnit.pack),
        DishRequirement(name: 'Huevo', quantity: 4, unit: MeasureUnit.unit, optional: true),
        DishRequirement(name: 'Lechuga', quantity: 1, unit: MeasureUnit.unit, optional: true),
      ],
    ),
    Dish(
      name: 'Pasta con salsa de tomate',
      emoji: '🍝',
      servings: 3,
      minutes: 25,
      aliases: ['spaghetti', 'tallarines rojos', 'pasta roja'],
      nutritionPerServing: Macros(kcal: 520, protein: 18, carbs: 88, fat: 12),
      requirements: [
        DishRequirement(name: 'Tallarín', quantity: 400, unit: MeasureUnit.gram),
        DishRequirement(name: 'Tomate', quantity: 4, unit: MeasureUnit.unit),
        DishRequirement(name: 'Cebolla', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Ajo', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Carne molida', quantity: 300, unit: MeasureUnit.gram, optional: true),
        DishRequirement(name: 'Queso parmesano', quantity: 50, unit: MeasureUnit.gram, optional: true),
      ],
    ),
    Dish(
      name: 'Ensalada fresca',
      emoji: '🥗',
      servings: 2,
      minutes: 10,
      aliases: ['ensalada'],
      nutritionPerServing: Macros(kcal: 210, protein: 5, carbs: 14, fat: 15),
      requirements: [
        DishRequirement(name: 'Lechuga', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Tomate', quantity: 2, unit: MeasureUnit.unit),
        DishRequirement(name: 'Palta', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Limón', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Aceite', quantity: 20, unit: MeasureUnit.milliliter),
        DishRequirement(name: 'Choclo', quantity: 1, unit: MeasureUnit.unit, optional: true),
      ],
    ),
    Dish(
      name: 'Panqueques',
      emoji: '🥞',
      servings: 3,
      minutes: 20,
      aliases: ['pancakes', 'hotcakes'],
      nutritionPerServing: Macros(kcal: 380, protein: 12, carbs: 56, fat: 11),
      requirements: [
        DishRequirement(name: 'Harina', quantity: 250, unit: MeasureUnit.gram),
        DishRequirement(name: 'Leche', quantity: 300, unit: MeasureUnit.milliliter),
        DishRequirement(name: 'Huevo', quantity: 2, unit: MeasureUnit.unit),
        DishRequirement(name: 'Azúcar', quantity: 30, unit: MeasureUnit.gram),
        DishRequirement(name: 'Mantequilla', quantity: 30, unit: MeasureUnit.gram),
        DishRequirement(name: 'Plátano', quantity: 1, unit: MeasureUnit.unit, optional: true),
      ],
    ),
    Dish(
      name: 'Avena con frutas',
      emoji: '🥣',
      servings: 1,
      minutes: 10,
      aliases: ['avena'],
      nutritionPerServing: Macros(kcal: 340, protein: 12, carbs: 58, fat: 7),
      requirements: [
        DishRequirement(name: 'Avena', quantity: 60, unit: MeasureUnit.gram),
        DishRequirement(name: 'Leche', quantity: 250, unit: MeasureUnit.milliliter),
        DishRequirement(name: 'Plátano', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Fresa', quantity: 80, unit: MeasureUnit.gram, optional: true),
      ],
    ),
    Dish(
      name: 'Sopa de lentejas',
      emoji: '🍜',
      servings: 4,
      minutes: 45,
      aliases: ['lentejas', 'guiso de lentejas'],
      nutritionPerServing: Macros(kcal: 390, protein: 22, carbs: 58, fat: 7),
      requirements: [
        DishRequirement(name: 'Lentejas', quantity: 400, unit: MeasureUnit.gram),
        DishRequirement(name: 'Zanahoria', quantity: 2, unit: MeasureUnit.unit),
        DishRequirement(name: 'Cebolla', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Ajo', quantity: 1, unit: MeasureUnit.unit),
        DishRequirement(name: 'Comino', quantity: 1, unit: MeasureUnit.pack, optional: true),
        DishRequirement(name: 'Papa', quantity: 300, unit: MeasureUnit.gram, optional: true),
      ],
    ),
  ];

  // ---------------------------------------------------------------------------
  // Despensa inicial de demostración
  // ---------------------------------------------------------------------------
  static List<PantryItem> demoPantry(DateTime now) {
    PantryItem item(String id, String name, double q, MeasureUnit u,
            PantryCategory c, {int? expiresIn}) =>
        PantryItem(
          id: 'demo_$id',
          name: name,
          quantity: q,
          unit: u,
          category: c,
          source: PantrySource.catalog,
          addedAt: now,
          expiresAt: expiresIn == null ? null : now.add(Duration(days: expiresIn)),
        );

    return [
      item('1', 'Tallarín', 500, MeasureUnit.gram, PantryCategory.grains, expiresIn: 200),
      item('2', 'Arroz', 2, MeasureUnit.kilogram, PantryCategory.grains, expiresIn: 300),
      item('3', 'Huevo', 6, MeasureUnit.unit, PantryCategory.dairy, expiresIn: 12),
      item('4', 'Tomate', 3, MeasureUnit.unit, PantryCategory.vegetables, expiresIn: 2),
      item('5', 'Cebolla', 2, MeasureUnit.unit, PantryCategory.vegetables, expiresIn: 15),
      item('6', 'Ajo', 1, MeasureUnit.unit, PantryCategory.vegetables, expiresIn: 25),
      item('7', 'Espinaca', 250, MeasureUnit.gram, PantryCategory.vegetables, expiresIn: 1),
      item('8', 'Queso', 200, MeasureUnit.gram, PantryCategory.dairy, expiresIn: 6),
      item('9', 'Leche', 1, MeasureUnit.liter, PantryCategory.dairy, expiresIn: 4),
      item('10', 'Aceite', 1, MeasureUnit.liter, PantryCategory.pantry),
      item('11', 'Sal', 1, MeasureUnit.kilogram, PantryCategory.condiments),
      item('12', 'Pollo', 500, MeasureUnit.gram, PantryCategory.proteins, expiresIn: 2),
      item('13', 'Papa', 1, MeasureUnit.kilogram, PantryCategory.vegetables, expiresIn: 20),
      item('14', 'Plátano', 3, MeasureUnit.unit, PantryCategory.fruits, expiresIn: 3),
    ];
  }

  // ---------------------------------------------------------------------------
  // Nutrición del día (resumen estilo apps de salud)
  // ---------------------------------------------------------------------------
  static const DailyGoals goals = DailyGoals(
    target: Macros(kcal: 2100, protein: 130, carbs: 230, fat: 70),
  );

  static List<MealEntry> mealsFor(DateTime day) {
    final seed = day.weekday; // varía un poco según el día
    final base = DateTime(day.year, day.month, day.day);
    final all = [
      MealEntry(
        id: 'm_${seed}_1',
        name: 'Avena con frutas',
        type: MealType.breakfast,
        emoji: '🥣',
        eatenAt: base.add(const Duration(hours: 8)),
        macros: const Macros(kcal: 340, protein: 12, carbs: 58, fat: 7),
      ),
      MealEntry(
        id: 'm_${seed}_2',
        name: seed.isEven ? 'Arroz con pollo' : 'Tallarines verdes',
        type: MealType.lunch,
        emoji: seed.isEven ? '🍛' : '🍝',
        eatenAt: base.add(const Duration(hours: 13, minutes: 30)),
        macros: seed.isEven
            ? const Macros(kcal: 640, protein: 38, carbs: 72, fat: 20)
            : const Macros(kcal: 610, protein: 22, carbs: 78, fat: 24),
      ),
      MealEntry(
        id: 'm_${seed}_3',
        name: 'Yogur con plátano',
        type: MealType.snack,
        emoji: '🍌',
        eatenAt: base.add(const Duration(hours: 17)),
        macros: const Macros(kcal: 220, protein: 9, carbs: 38, fat: 4),
      ),
    ];
    // Días impares registran una comida menos, para que el selector se note.
    return seed.isOdd ? all.take(2).toList() : all;
  }
}
