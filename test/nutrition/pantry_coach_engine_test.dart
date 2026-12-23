import 'package:alacena/models/models.dart';
import 'package:alacena/screens/nutrition/data/food_repository.dart';
import 'package:alacena/screens/nutrition/domain/calorie_calculator.dart';
import 'package:alacena/screens/nutrition/domain/food_item.dart';
import 'package:alacena/screens/nutrition/domain/nutrition_target.dart';
import 'package:alacena/screens/nutrition/domain/pantry_coach_engine.dart';
import 'package:flutter_test/flutter_test.dart';

final _today = DateTime(2026, 6, 15);
final _repository = FoodRepository.instance;
final _engine = PantryCoachEngine();

PantryItem _item(
  String name, {
  double quantity = 1,
  MeasureUnit unit = MeasureUnit.unit,
  PantryCategory category = PantryCategory.other,
  int? expiresInDays,
}) {
  return PantryItem(
    id: 'test_${name.hashCode}',
    name: name,
    quantity: quantity,
    unit: unit,
    category: category,
    source: PantrySource.manual,
    addedAt: _today,
    expiresAt: expiresInDays == null
        ? null
        : _today.add(Duration(days: expiresInDays)),
  );
}

NutritionTarget _target({FitnessGoal goal = FitnessGoal.lose}) => NutritionTarget(
      kcal: 2000,
      protein: 140,
      carbs: 210,
      fat: 65,
      goal: goal,
      sourceLabel: 'Prueba',
    );

PantryCoachResult _analyze(
  List<PantryItem> items, {
  ProfileSettings profile = const ProfileSettings(),
  NutritionTarget? target,
  String notes = '',
}) {
  return _engine.analyze(
    items: items,
    profile: profile,
    target: target ?? _target(),
    personalizationNotes: notes,
    today: _today,
  );
}

void main() {
  group('matchFood', () {
    test('encuentra alimentos base en español', () {
      final chicken = PantryCoachEngine.matchFood('Pechuga de pollo', _repository);
      expect(chicken, isNotNull);
      expect(normalizeFoodText(chicken!.nameEs), contains('pollo'));

      final oats = PantryCoachEngine.matchFood('Avena', _repository);
      expect(oats, isNotNull);
      expect(normalizeFoodText(oats!.nameEs), contains('avena'));
    });

    test('resuelve sinónimos regionales como palta → aguacate', () {
      final avocado = PantryCoachEngine.matchFood('Palta', _repository);
      expect(avocado, isNotNull);
      expect(avocado!.category, FoodCategory.fruit);
      expect(normalizeFoodText(avocado.nameEs), contains('aguacate'));
    });

    test('tolera descriptores como "atún en lata"', () {
      final tuna = PantryCoachEngine.matchFood('Atún en lata', _repository);
      expect(tuna, isNotNull);
      expect(normalizeFoodText(tuna!.nameEs), contains('atun'));
    });

    test('no inventa una ficha para productos compuestos', () {
      expect(
        PantryCoachEngine.matchFood('Galletas de soda', _repository),
        isNull,
      );
    });
  });

  group('recomendaciones', () {
    test('separa recomendados, menos recomendados y sin datos', () {
      final result = _analyze([
        _item('Pechuga de pollo', quantity: 500, unit: MeasureUnit.gram, expiresInDays: 2),
        _item('Espinaca', quantity: 250, unit: MeasureUnit.gram, expiresInDays: 1),
        _item('Lentejas', quantity: 500, unit: MeasureUnit.gram),
        _item('Aceite de oliva', quantity: 1, unit: MeasureUnit.liter),
        _item('Galletas de soda'),
      ]);

      expect(result.recommended, isNotEmpty);
      expect(result.recommended.map((i) => i.displayName), contains('Espinaca'));
      expect(result.recommended.map((i) => i.displayName), contains('Pechuga de pollo'));
      expect(result.noData.map((i) => i.displayName), contains('Galletas de soda'));
      expect(result.filtered, isEmpty);

      final spinach = result.recommended.firstWhere((i) => i.displayName == 'Espinaca');
      expect(spinach.reasons.join(' '), contains('Úsalo primero'));
      expect(spinach.servingGrams, greaterThan(0));
      expect(spinach.servingMacros.kcal, greaterThan(0));
      expect(spinach.benefits, isNotNull);
    });

    test('respeta la porción disponible en la despensa', () {
      final result = _analyze([
        _item('Pechuga de pollo', quantity: 50, unit: MeasureUnit.gram),
      ]);

      final chicken = [...result.recommended, ...result.lessRecommended]
          .firstWhere((i) => i.displayName == 'Pechuga de pollo');
      expect(chicken.servingGrams, 50);
    });

    test('ordena lo que vence primero dentro de los recomendados', () {
      final result = _analyze([
        _item('Lentejas', quantity: 500, unit: MeasureUnit.gram),
        _item('Espinaca', quantity: 250, unit: MeasureUnit.gram, expiresInDays: 0),
      ]);

      expect(result.expiringNames, contains('Espinaca'));
      expect(result.recommended.first.displayName, 'Espinaca');
      expect(result.wasteTips.first, contains('Espinaca'));
    });

    test('marca los vencidos y no los recomienda', () {
      final result = _analyze([
        _item('Pechuga de pollo', quantity: 200, unit: MeasureUnit.gram, expiresInDays: -1),
      ]);

      expect(result.expired.map((i) => i.displayName), contains('Pechuga de pollo'));
      expect(result.recommended, isEmpty);
      expect(result.lessRecommended, isEmpty);
      expect(result.expired.first.filterReason, 'Vencido');
    });
  });

  group('filtros personalizados', () {
    test('una dieta vegana excluye carnes, pescados, lácteos y huevo', () {
      final result = _analyze(
        [
          _item('Pechuga de pollo', quantity: 300, unit: MeasureUnit.gram),
          _item('Queso', quantity: 200, unit: MeasureUnit.gram),
          _item('Huevo'),
          _item('Lentejas', quantity: 500, unit: MeasureUnit.gram),
          _item('Espinaca', quantity: 200, unit: MeasureUnit.gram),
        ],
        profile: const ProfileSettings(diet: DietType.vegan),
      );

      final filtered = result.filtered.map((i) => i.displayName).toSet();
      expect(filtered, containsAll(['Pechuga de pollo', 'Queso', 'Huevo']));
      expect(result.recommended.map((i) => i.displayName), contains('Lentejas'));
    });

    test('los ingredientes excluidos se filtran sin confundir sal con salmón', () {
      final result = _analyze(
        [
          _item('Tomate', quantity: 3),
          _item('Salmón', quantity: 200, unit: MeasureUnit.gram),
        ],
        profile: const ProfileSettings(excludedIngredients: ['tomate', 'sal']),
      );

      final filtered = result.filtered.map((i) => i.displayName).toSet();
      expect(filtered, contains('Tomate'));
      expect(filtered, isNot(contains('Salmón')));
      expect(
        result.recommended.map((i) => i.displayName),
        contains('Salmón'),
      );
    });
  });

  group('personalización y objetivo', () {
    test('traduce "tengo el pelo seco" a nutrientes y lo explica', () {
      final result = _analyze(
        [_item('Lentejas', quantity: 500, unit: MeasureUnit.gram)],
        notes: 'Tengo el pelo seco',
      );

      expect(result.personalization.hasFocus, isTrue);
      expect(result.personalization.focuses.first.id, 'hair');
      expect(result.personalization.summary.toLowerCase(), contains('folículo'));

      final lentils = [...result.recommended, ...result.lessRecommended]
          .firstWhere((i) => i.displayName == 'Lentejas');
      expect(lentils.reasons.join(' ').toLowerCase(), contains('cabello'));
    });

    test('ganar músculo puntúa mejor un alimento calórico que perder grasa', () {
      final items = [_item('Aceite de oliva', quantity: 1, unit: MeasureUnit.liter)];

      final lose = _analyze(items, target: _target(goal: FitnessGoal.lose));
      final gain = _analyze(items, target: _target(goal: FitnessGoal.gain));

      final loseOil = [...lose.recommended, ...lose.lessRecommended].first;
      final gainOil = [...gain.recommended, ...gain.lessRecommended].first;
      expect(gainOil.score, greaterThan(loseOil.score));
    });
  });
}
