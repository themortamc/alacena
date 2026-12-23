import 'package:alacena/models/models.dart';
import 'package:alacena/screens/nutrition/data/food_repository.dart';
import 'package:alacena/screens/nutrition/data/nutrition_profile_store.dart';
import 'package:alacena/screens/nutrition/domain/benefit_catalog.dart';
import 'package:alacena/screens/nutrition/domain/food_item.dart';
import 'package:alacena/screens/nutrition/domain/hydration_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final repository = FoodRepository.instance;

  group('Catálogo de beneficios', () {
    test('incluye los beneficios pedidos y no inventa dolor de cabeza', () {
      final ids = BenefitCatalog.all.map((f) => f.id).toSet();
      expect(ids, containsAll(['heart', 'thyroid', 'antioxidants', 'blood']));
      expect(
        BenefitCatalog.all.any(
          (f) => f.title.toLowerCase().contains('dolor'),
        ),
        isFalse,
      );
    });

    test('cada beneficio usa nutrientes con referencia conocida', () {
      for (final focus in BenefitCatalog.all) {
        expect(focus.nutrients, isNotEmpty);
        for (final key in focus.nutrients) {
          expect(BenefitCatalog.references.containsKey(key), isTrue,
              reason: '$key en ${focus.id}');
        }
      }
    });

    test('ordena alimentos y explica el nutriente que aporta', () {
      final thyroid = BenefitCatalog.byId('thyroid')!;
      final matches = BenefitCatalog.foodsFor(
        thyroid,
        repository: repository,
      );
      expect(matches, isNotEmpty);
      expect(matches.first.highlights, isNotEmpty);
      expect(
        matches.first.highlights.any((h) => h.key == 'selenium' || h.key == 'zinc'),
        isTrue,
      );
      expect(matches.first.score, greaterThanOrEqualTo(matches.last.score));
    });

    test('respeta la dieta vegana y las exclusiones', () {
      const vegan = ProfileSettings(diet: DietType.vegan);
      const heart = BenefitFocus(
        id: 'heart',
        title: 'Corazón',
        emoji: '❤️',
        summary: '',
        nutrients: ['omega3', 'potassium', 'magnesium', 'fiber'],
      );
      final matches = BenefitCatalog.foodsFor(
        heart,
        repository: repository,
        profile: vegan,
      );
      expect(matches, isNotEmpty);
      expect(
        matches.any((m) =>
            m.food.category == FoodCategory.poultry ||
            m.food.category == FoodCategory.fish ||
            m.food.category == FoodCategory.beef),
        isFalse,
      );

      const noNuts = ProfileSettings(excludedIngredients: ['almendra']);
      final filtered = BenefitCatalog.foodsFor(
        heart,
        repository: repository,
        profile: noNuts,
      );
      expect(
        filtered.any((m) =>
            m.food.nameEs.toLowerCase().contains('almendra')),
        isFalse,
      );
    });
  });

  group('Hidratación', () {
    test('usa 35 ml por kg y suma el ejercicio', () {
      final plan = HydrationCalculator.calculate(const HydrationInput(
        weightKg: 70,
        age: 30,
        exerciseMinutes: 0,
        hotClimate: false,
      ));
      expect(plan.baseMl, 2450);
      expect(plan.totalMl, 2450);

      final active = HydrationCalculator.calculate(const HydrationInput(
        weightKg: 70,
        age: 30,
        exerciseMinutes: 60,
        hotClimate: false,
      ));
      expect(active.exerciseMl, 500);
      expect(active.totalMl, 2950);
    });

    test('baja a 30 ml/kg desde los 65 y aplica clima caluroso', () {
      final older = HydrationCalculator.calculate(const HydrationInput(
        weightKg: 70,
        age: 70,
        exerciseMinutes: 0,
        hotClimate: false,
      ));
      expect(older.baseMl, 2100);

      final hot = HydrationCalculator.calculate(const HydrationInput(
        weightKg: 70,
        age: 30,
        exerciseMinutes: 0,
        hotClimate: true,
      ));
      expect(hot.climateMl, 245);
      expect(hot.totalMl, 2695);
    });

    test('guarda y recupera el plan en el almacén del módulo', () async {
      final store = InMemoryNutritionProfileStore();
      final plan = HydrationCalculator.calculate(const HydrationInput(
        weightKg: 82,
        age: 41,
        exerciseMinutes: 30,
        hotClimate: true,
      ));
      await store.saveHydration(plan);
      final loaded = await store.loadHydration();
      expect(loaded, isNotNull);
      expect(loaded!.totalMl, plan.totalMl);
      expect(loaded.input.weightKg, 82);
    });
  });
}
