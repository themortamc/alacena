import 'package:alacena/models/models.dart';
import 'package:alacena/screens/home/cubit/pantry_cubit.dart';
import 'package:alacena/screens/home/cubit/shopping_list_cubit.dart';
import 'package:alacena/screens/home/data/pantry_repository.dart';
import 'package:alacena/screens/home/data/shopping_list_repository.dart';
import 'package:alacena/screens/home/domain/dish_matcher.dart';
import 'package:alacena/services/service_models.dart' show DetectedIngredient;
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 10, 9);

  Future<PantryCubit> makeCubit([List<PantryItem> initial = const []]) async {
    final cubit = PantryCubit(repository: InMemoryPantryRepository(initial), clock: () => now);
    await cubit.load();
    return cubit;
  }

  test('fusiona duplicados y suma cantidades con conversión', () async {
    final cubit = await makeCubit();
    await cubit.addItems([
      PantryItem(id: 'a', name: 'Arroz', quantity: 1, unit: MeasureUnit.kilogram, category: PantryCategory.grains, source: PantrySource.manual, addedAt: now),
    ]);
    await cubit.addItems([
      PantryItem(id: 'b', name: 'arroz', quantity: 500, unit: MeasureUnit.gram, category: PantryCategory.grains, source: PantrySource.receipt, addedAt: now),
    ]);
    expect(cubit.state.items, hasLength(1));
    expect(cubit.state.items.single.quantity, 1.5);
  });

  test('importa lo detectado por la IA interpretando cantidad y unidad', () async {
    final cubit = await makeCubit();
    await cubit.importDetected(const [
      DetectedIngredient(name: 'tomates', quantity: '4 unidades', expiresInDays: 5),
      DetectedIngredient(name: 'Leche', quantity: '1 litro'),
    ]);
    final items = cubit.state.items;
    expect(items, hasLength(2));
    final tomate = items.firstWhere((i) => i.name == 'Tomates');
    expect(tomate.quantity, 4);
    expect(tomate.category, PantryCategory.vegetables);
    expect(items.firstWhere((i) => i.name == 'Leche').unit, MeasureUnit.liter);
  });

  test('bajar la cantidad a cero elimina el insumo', () async {
    final cubit = await makeCubit([
      PantryItem(id: 'h', name: 'Huevo', quantity: 1, unit: MeasureUnit.unit, category: PantryCategory.dairy, source: PantrySource.manual, addedAt: now),
    ]);
    final removed = await cubit.changeQuantity('h', -1);
    expect(removed?.name, 'Huevo');
    expect(cubit.state.items, isEmpty);
  });

  test('"Cociné este plato" descuenta ingredientes', () async {
    final cubit = await makeCubit([
      PantryItem(id: 'h', name: 'Huevo', quantity: 6, unit: MeasureUnit.unit, category: PantryCategory.dairy, source: PantrySource.manual, addedAt: now),
      PantryItem(id: 'e', name: 'Espinaca', quantity: 100, unit: MeasureUnit.gram, category: PantryCategory.vegetables, source: PantrySource.manual, addedAt: now),
    ]);
    const dish = Dish(
      name: 'Tortilla',
      emoji: '🍳',
      servings: 2,
      minutes: 10,
      nutritionPerServing: Macros.zero,
      requirements: [
        DishRequirement(name: 'Huevo', quantity: 4, unit: MeasureUnit.unit),
        DishRequirement(name: 'Espinaca', quantity: 100, unit: MeasureUnit.gram),
      ],
    );
    await cubit.cookDish(dish);
    expect(cubit.state.items.single.name, 'Huevo');
    expect(cubit.state.items.single.quantity, 2);
  });

  test('si falla el guardado se mantiene el cambio y se avisa', () async {
    final repo = InMemoryPantryRepository()..failOnSave = true;
    final cubit = PantryCubit(repository: repo, clock: () => now);
    await cubit.load();
    await cubit.addFromCatalog([Mocks.ingredientCatalog.first]);
    expect(cubit.state.items, hasLength(1));
    expect(cubit.state.message, isNotNull);
  });

  test('faltantes de un plato van a la lista y los comprados vuelven a la despensa', () async {
    final pantry = await makeCubit();
    final shopping = ShoppingListCubit(repository: InMemoryShoppingListRepository());
    await shopping.load();

    final dish = Mocks.dishCatalog.firstWhere((d) => d.name == 'Ensalada fresca');
    final availability = DishMatcher.evaluate(dish, pantry.state.items, today: now);
    final added = await shopping.addMissing(availability);
    expect(added, availability.toBuy.length);

    for (final i in shopping.state.items) {
      await shopping.toggle(i.id);
    }
    final bought = await shopping.takeBought();
    await pantry.addItems(bought);

    expect(shopping.state.items, isEmpty);
    final after = DishMatcher.evaluate(dish, pantry.state.items, today: now);
    expect(after.canCookNow, isTrue);
  });
}
