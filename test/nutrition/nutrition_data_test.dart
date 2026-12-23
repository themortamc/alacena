import 'package:alacena/screens/nutrition/data/food_repository.dart';
import 'package:alacena/screens/nutrition/domain/benefit_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final repository = FoodRepository.instance;

  group('Base de alimentos', () {
    test('carga miles de alimentos individuales', () {
      expect(repository.count, greaterThan(2900));
      expect(repository.all.every((food) => food.nameEs.isNotEmpty), isTrue);
      expect(repository.all.every((food) => food.kcal >= 0), isTrue);
    });

    test('no repite alimentos por nombre', () {
      final names = repository.all.map((food) => food.nameEs.toLowerCase()).toList();
      expect(names.toSet().length, names.length);
    });

    test('busca sin acentos ni mayúsculas', () {
      final results = repository.search('SALMON');
      expect(results, isNotEmpty);
      expect(normalizeFoodText(results.first.nameEs), contains('salmon'));
    });

    test('busca también por el nombre en inglés', () {
      final results = repository.search('chicken breast');
      expect(results, isNotEmpty);
      expect(
        results.any((food) => food.nameEn.toLowerCase().contains('chicken breast')),
        isTrue,
      );
    });

    test('encuentra alimentos por id de USDA', () {
      final first = repository.all.first;
      expect(repository.byId(first.fdcId)?.nameEs, first.nameEs);
    });
  });

  group('Beneficios', () {
    test('todos los alimentos reciben al menos un beneficio', () {
      const engine = BenefitEngine();
      for (var i = 0; i < repository.count; i += 25) {
        final report = engine.analyze(repository.all[i]);
        expect(report.benefits, isNotEmpty, reason: repository.all[i].nameEs);
        expect(
          report.benefits.every((benefit) => benefit.description.trim().isNotEmpty),
          isTrue,
        );
      }
    });

    test('el salmón destaca por omega-3', () {
      final salmon = repository.search('salmon').first;
      final report = const BenefitEngine().analyze(salmon);
      expect(report.benefits.any((benefit) => benefit.id == 'omega3'), isTrue);
    });

    test('las semillas de sésamo destacan por hierro', () {
      final sesame = repository.all.firstWhere(
        (food) => food.nameEs.startsWith('Semillas de sésamo'),
      );
      final report = const BenefitEngine().analyze(sesame);
      expect(report.benefits.any((benefit) => benefit.id == 'iron'), isTrue);
    });
  });
}
