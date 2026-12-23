import 'dart:convert';

import 'package:alacena/models/models.dart';
import 'package:alacena/screens/home/cubit/pantry_cubit.dart';
import 'package:alacena/screens/home/cubit/profile_cubit.dart';
import 'package:alacena/screens/home/data/ai_dish_recipe_source.dart';
import 'package:alacena/screens/home/data/dish_recipe_source.dart';
import 'package:alacena/screens/home/data/pantry_repository.dart';
import 'package:alacena/screens/home/data/profile_repository.dart';
import 'package:alacena/screens/home/domain/diet_rules.dart';
import 'package:alacena/services/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Dish dish(String name) => Mocks.dishCatalog.firstWhere((d) => d.name == name);

void main() {
  final now = DateTime(2026, 12, 10, 9);

  group('Datos de demostración', () {
    test('se siembran una sola vez y se quitan sin tocar lo del usuario', () async {
      final repo = InMemoryPantryRepository();
      final cubit = PantryCubit(repository: repo, clock: () => now);
      await cubit.load();
      await cubit.addItems([
        PantryItem(id: 'mio', name: 'Mango', quantity: 2, unit: MeasureUnit.unit, category: PantryCategory.fruits, source: PantrySource.manual, addedAt: now),
      ]);

      await cubit.seedDemoIfNeeded();
      final withDemo = cubit.state.items.length;
      expect(withDemo, greaterThan(1));

      await cubit.removeDemoData();
      expect(cubit.state.items.single.id, 'mio');

      // Ya se sembró antes: no vuelve a aparecer sola.
      await cubit.seedDemoIfNeeded();
      expect(cubit.state.items, hasLength(1));

      // Pero el interruptor sí la vuelve a agregar.
      await cubit.addDemoData();
      expect(cubit.state.items, hasLength(withDemo));
    });
  });

  group('Perfil', () {
    test('las metas cambian en pasos y respetan límites', () async {
      final cubit = ProfileCubit(repository: InMemoryProfileRepository());
      await cubit.load();
      final base = cubit.state.settings.goals.kcal;
      await cubit.stepGoal(MacroKind.kcal, 2);
      expect(cubit.state.settings.goals.kcal, base + 100);
      await cubit.setHouseholdSize(99);
      expect(cubit.state.settings.householdSize, 12);
      await cubit.toggleExcluded('Aguacate');
      await cubit.toggleExcluded('palta'); // mismo ingrediente → se quita
      expect(cubit.state.settings.excludedIngredients, isEmpty);
    });

    test('se guarda y se vuelve a leer', () async {
      final repo = InMemoryProfileRepository();
      final cubit = ProfileCubit(repository: repo);
      await cubit.load();
      await cubit.setDiet(DietType.vegan);
      final again = ProfileCubit(repository: repo);
      await again.load();
      expect(again.state.settings.diet, DietType.vegan);
    });
  });

  group('Porciones y dieta', () {
    test('escalar un plato redondea unidades hacia arriba', () {
      final tortilla = dish('Tortilla de verduras'); // 2 porciones, 4 huevos
      final scaled = tortilla.scaledTo(3);
      expect(scaled.servings, 3);
      expect(scaled.requirements.first.quantity, 6);
      final one = tortilla.scaledTo(1);
      expect(one.requirements.firstWhere((r) => r.name == 'Tomate').quantity, 1);
    });

    test('reglas de dieta e ingredientes evitados', () {
      expect(DietRules.allows(dish('Arroz con pollo'), DietType.vegetarian), isFalse);
      expect(DietRules.allows(dish('Tortilla de verduras'), DietType.vegetarian), isTrue);
      expect(DietRules.allows(dish('Tortilla de verduras'), DietType.vegan), isFalse);
      expect(DietRules.conflicts(dish('Ensalada fresca'), ['aguacate']), ['Palta']);
    });
  });

  group('AiDishRecipeSource', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('sin IA configurada usa el catálogo local', () async {
      final config = AiConfigService();
      await config.load();
      if (config.hasCloudKey) return; // el entorno trae keys por --dart-define
      final source = AiDishRecipeSource(config: config);
      final r = await source.find('tallarines verdes');
      expect(r, isA<DishFound>());
    });

    test('usa la respuesta de la IA y, si falla, cae al catálogo', () async {
      final config = AiConfigService();
      await config.load();
      await config.update(mode: AiMode.geminiCloud, geminiApiKey: 'test-key');

      final aiJson = jsonEncode({
        'found': true,
        'name': 'ceviche',
        'emoji': '🐟',
        'servings': 2,
        'minutes': 20,
        'nutritionPerServing': {'kcal': 300, 'protein': 35, 'carbs': 12, 'fat': 8},
        'ingredients': [
          {'name': 'Pescado', 'quantity': 500, 'unit': 'g', 'optional': false},
          {'name': 'Limón', 'quantity': 8, 'unit': 'u', 'optional': false},
          {'name': 'Choclo', 'quantity': 1, 'unit': 'u', 'optional': true},
        ],
      });
      final ok = MockClient((_) async => http.Response(
            jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {'text': '```json\n$aiJson\n```'},
                    ],
                  },
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          ));
      final source = AiDishRecipeSource(config: config, client: CloudAiClient(httpClient: ok));
      final found = await source.find('ceviche');
      expect(found, isA<DishFound>());
      final d = (found as DishFound).dish;
      expect(d.name, 'Ceviche');
      expect(d.requirements, hasLength(3));
      expect(d.requirements.first.unit, MeasureUnit.gram);

      final failing = MockClient((_) async => http.Response('error', 500));
      final fallback = AiDishRecipeSource(config: config, client: CloudAiClient(httpClient: failing));
      expect(await fallback.find('arroz con pollo'), isA<DishFound>());
      expect(await fallback.find('ceviche'), isA<DishNotFound>());
    });
  });
}
