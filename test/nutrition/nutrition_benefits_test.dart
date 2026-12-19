import 'package:alacena/screens/nutrition/data/food_repository.dart';
import 'package:alacena/screens/nutrition/domain/benefit_catalog.dart';
import 'package:alacena/screens/home/hydration/hydration_goal.dart';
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
  });

  test('Agua: 35 ml por kg de peso, en pasos de 50 ml y con límites', () {
    expect(HydrationGoal.forWeight(null), 2000);
    expect(HydrationGoal.forWeight(78.5), 2750);
    expect(HydrationGoal.forWeight(70), 2450);
    expect(HydrationGoal.forWeight(35), 1500); // piso
    expect(HydrationGoal.forWeight(200), 5000); // techo
  });
}
