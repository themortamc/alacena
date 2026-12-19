import 'package:alacena/screens/home/cubit/day_log_cubit.dart';
import 'package:alacena/screens/home/data/meal_log_repository.dart';
import 'package:alacena/screens/nutrition/data/food_repository.dart';
import 'package:alacena/screens/nutrition/domain/food_item.dart';
import 'package:alacena/screens/nutrition/domain/household_measure.dart';
import 'package:alacena/screens/nutrition/food_detail_screen.dart';
import 'package:alacena/theme/app_theme.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

FoodItem food(String exactName) =>
    FoodRepository.instance.all.firstWhere((f) => f.nameEs == exactName);

void main() {
  group('Medidas caseras', () {
    test('carne se mide con la palma (100 g)', () {
      final m = HouseholdMeasures.forFood(food('Pollo con piel, asado'));
      expect(m.first.label, 'Palma');
      expect(m.first.grams, 100);
    });

    test('huevo entero ofrece la unidad; el huevo en polvo no', () {
      expect(HouseholdMeasures.forFood(food('Huevo entero, cocido')).first.label, 'Huevo');
      expect(HouseholdMeasures.forFood(food('Sustituto de huevo en polvo')).map((m) => m.label), isNot(contains('Huevo')));
    });

    test('buscar "huevo" da huevo de verdad, no el sustituto', () {
      final first = FoodRepository.instance.search('huevo').first;
      expect(first.nameEs.toLowerCase(), isNot(contains('sustituto')));
      expect(first.kcal, greaterThan(100)); // huevo entero ≈ 140 kcal/100 g
    });

    test('banana y manzana tienen unidad', () {
      expect(HouseholdMeasures.forFood(food('Plátano, crudo')).first.label, 'Banana');
      expect(HouseholdMeasures.forFood(food('Manzana con piel, cruda')).first.label, 'Manzana');
    });

    test('todas las categorías tienen al menos una medida con gramos positivos', () {
      final seen = <FoodCategory>{};
      for (final f in FoodRepository.instance.all) {
        if (!seen.add(f.category)) continue;
        final m = HouseholdMeasures.forFood(f);
        expect(m, isNotEmpty, reason: f.category.name);
        expect(m.every((x) => x.grams > 0), isTrue, reason: f.category.name);
      }
      expect(seen, FoodCategory.values.toSet());
    });

    test('avisa medir cocido solo en cereales o legumbres crudos o secos', () {
      final rawRice = FoodRepository.instance.all.firstWhere(
          (f) => f.category == FoodCategory.grain && f.nameEs.toLowerCase().contains('arroz') && f.nameEs.toLowerCase().contains('crud'));
      expect(HouseholdMeasures.measuredCooked(rawRice), isTrue);
      expect(HouseholdMeasures.measuredCooked(food('Pollo con piel, crudo')), isFalse);
      // Crudo: no se ofrece puño, solo cucharada.
      expect(HouseholdMeasures.forFood(rawRice).map((m) => m.label), ['Cucharada']);
    });

    test('ninguna categoría repite el nombre de una medida', () {
      for (final f in FoodRepository.instance.all) {
        final labels = HouseholdMeasures.forFood(f).map((m) => m.label).toList();
        expect(labels.toSet().length, labels.length, reason: f.nameEs);
      }
    });

    test('micronutrientes alineados: el pollo no trae 73 g de omega-3', () {
      final pollo = food('Pollo, asado');
      expect(pollo.omega3 ?? 0, lessThan(1));
      expect(pollo.sodium, 79); // mg
      expect(pollo.choline, 73.3); // mg: el valor que antes caía en omega-3
      expect(pollo.iron, 1.66);
    });

    test('formatHalves', () {
      expect(formatHalves(0.5), '½');
      expect(formatHalves(1), '1');
      expect(formatHalves(1.5), '1½');
      expect(formatHalves(3), '3');
    });
  });

  testWidgets('ficha: 1½ palmas de pollo se registran en el diario con sus macros', (tester) async {
    final repo = MockMealLogRepository();
    final log = DayLogCubit(repository: repo);
    final pollo = food('Pollo con piel, asado');
    // Pantalla alta: la tarjeta de porción entra entera sin scroll.
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: BlocProvider<DayLogCubit>.value(value: log, child: FoodDetailScreen(food: pollo)),
    ));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('¿Cuánto comiste?'), findsOneWidget);
    expect(find.text('1 × palma'), findsOneWidget);
    expect(find.text('≈ 100 g'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(RegExp('Aumentar|Sumar|Más')).first);
    await tester.pump();
    expect(find.text('1½ × palma'), findsOneWidget);
    expect(find.text('≈ 150 g'), findsOneWidget);

    await tester.tap(find.text('Registrar en el diario'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Registrar otra vez'), findsOneWidget);

    final saved = await repo.mealsFor(DateTime.now());
    expect(saved.single.name, 'Pollo con piel, asado · 1½ palma');
    expect(saved.single.macros.kcal, (pollo.kcal * 1.5).round());
    expect(saved.single.macros.protein, (pollo.protein * 1.5).round());
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 1)); // deja terminar el aviso
    }
    await log.close();
  });
}
