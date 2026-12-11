import 'package:alacena/models/models.dart';
import 'package:alacena/screens/home/data/dish_recipe_source.dart';
import 'package:alacena/screens/home/domain/dish_matcher.dart';
import 'package:flutter_test/flutter_test.dart';

PantryItem item(String name, double q, MeasureUnit u, {DateTime? expiresAt}) => PantryItem(
      id: name,
      name: name,
      quantity: q,
      unit: u,
      category: PantryCategory.other,
      source: PantrySource.manual,
      addedAt: DateTime(2026, 1, 1),
      expiresAt: expiresAt,
    );

void main() {
  final today = DateTime(2026, 12, 10);
  const dish = Dish(
    name: 'Tortilla',
    emoji: '🍳',
    servings: 2,
    minutes: 10,
    nutritionPerServing: Macros.zero,
    requirements: [
      DishRequirement(name: 'Huevo', quantity: 4, unit: MeasureUnit.unit),
      DishRequirement(name: 'Espinaca', quantity: 100, unit: MeasureUnit.gram),
      DishRequirement(name: 'Leche', quantity: 200, unit: MeasureUnit.milliliter),
      DishRequirement(name: 'Queso', quantity: 50, unit: MeasureUnit.gram, optional: true),
    ],
  );

  test('clasifica tengo / poco / me falta y convierte unidades', () {
    final pantry = [
      item('Huevos', 2, MeasureUnit.unit), // poco
      item('Espinaca', 0.25, MeasureUnit.kilogram), // 250 g → tengo
    ];
    final r = DishMatcher.evaluate(dish, pantry, today: today);

    expect(r.items[0].status, AvailabilityStatus.low);
    expect(r.items[0].missingQuantity, 2);
    expect(r.items[1].status, AvailabilityStatus.have);
    expect(r.items[2].status, AvailabilityStatus.missing);
    expect(r.items[3].status, AvailabilityStatus.missing);

    // El queso es opcional: no cuenta para comprar.
    expect(r.toBuy.map((e) => e.requirement.name), ['Huevo', 'Leche']);
    expect(r.canCookNow, isFalse);
    expect(r.readiness, closeTo(1 / 3, 0.001));
  });

  test('un insumo vencido cuenta como faltante', () {
    final pantry = [
      item('Leche', 1, MeasureUnit.liter, expiresAt: today.subtract(const Duration(days: 1))),
    ];
    final r = DishMatcher.evaluate(dish, pantry, today: today);
    expect(r.items[2].status, AvailabilityStatus.missing);
    expect(r.items[2].note, isNotNull);
  });

  test('unidades no comparables: basta con tenerlo', () {
    final pantry = [item('Espinaca', 1, MeasureUnit.pack)];
    final r = DishMatcher.evaluate(dish, pantry, today: today);
    expect(r.items[1].status, AvailabilityStatus.have);
  });

  group('LocalDishCatalog', () {
    const catalog = LocalDishCatalog();

    test('encuentra por nombre, alias y con errores de tipeo', () async {
      expect(await catalog.find('Tallarines Verdes'), isA<DishFound>());
      expect(await catalog.find('omelette'), isA<DishFound>());
      final typo = await catalog.find('aji de galina');
      expect(typo, isA<DishFound>());
      expect((typo as DishFound).dish.name, 'Ají de gallina');
    });

    test('sugiere platos cuando no lo conoce', () async {
      final r = await catalog.find('sushi');
      expect(r, isA<DishNotFound>());
    });
  });
}
