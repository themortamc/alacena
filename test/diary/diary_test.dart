import 'package:alacena/main.dart';
import 'package:alacena/models/models.dart';
import 'package:alacena/screens/home/cubit/day_log_cubit.dart';
import 'package:alacena/screens/home/data/meal_log_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

MealEntry meal(String id, DateTime at, {int kcal = 500}) => MealEntry(
      id: id,
      name: 'Plato $id',
      type: MealType.lunch,
      emoji: '🍽️',
      eatenAt: at,
      macros: Macros(kcal: kcal, protein: 40, carbs: 50, fat: 15),
    );

void main() {
  final now = DateTime(2026, 12, 19, 13);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('LocalMealLogRepository', () {
    test('guarda, lee por día y borra solo la comida indicada', () async {
      final repo = LocalMealLogRepository(clock: () => now);
      await repo.add(meal('a', now));
      await repo.add(meal('b', now));
      await repo.add(meal('ayer', now.subtract(const Duration(days: 1))));

      var today = await repo.mealsFor(now, includeDemo: false);
      expect(today.map((m) => m.id), ['a', 'b']);

      await repo.remove('a');
      today = await repo.mealsFor(now, includeDemo: false);
      expect(today.map((m) => m.id), ['b']);

      // Persiste: otra instancia lee lo mismo y el día anterior queda intacto.
      final again = LocalMealLogRepository(clock: () => now);
      expect((await again.mealsFor(now, includeDemo: false)).map((m) => m.id), ['b']);
      expect(await again.mealsFor(now.subtract(const Duration(days: 1)), includeDemo: false), hasLength(1));
    });

    test('borrar un id inexistente o de ejemplo no rompe nada', () async {
      final repo = LocalMealLogRepository(clock: () => now);
      await repo.add(meal('a', now));
      await repo.remove('no-existe');
      await repo.remove('m_5_1');
      expect(await repo.mealsFor(now, includeDemo: false), hasLength(1));
    });
  });

  test('DayLogCubit suma lo consumido y lo descuenta al borrar', () async {
    final cubit = DayLogCubit(repository: LocalMealLogRepository(clock: () => now), clock: () => now);
    await cubit.setDemoEnabled(false);
    await cubit.addMeal(meal('a', now, kcal: 600));
    await cubit.addMeal(meal('b', now, kcal: 400));
    expect(cubit.state.consumed.kcal, 1000);
    expect(cubit.state.consumed.protein, 80);

    await cubit.removeMeal('a');
    expect(cubit.state.consumed.kcal, 400);
    await cubit.close();
  });

  testWidgets('Diario: muestra la comida guardada y se borra deslizando', (tester) async {
    final at = DateTime.now();
    SharedPreferences.setMockInitialValues({
      'alacena_meals_v1':
          '[{"id":"scan_1","name":"Pollo con arroz","type":"lunch","emoji":"🍗","eatenAt":"${at.toIso8601String()}","kcal":610,"protein":45,"carbs":70,"fat":14}]',
    });
    await tester.pumpWidget(const AlacenaApp());
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    await tester.tap(find.text('Diario').last);
    await tester.pumpAndSettle();
    expect(find.text('Foto del plato'), findsOneWidget);
    expect(find.text('Buscar alimento'), findsOneWidget);

    final tile = find.text('Pollo con arroz');
    await tester.scrollUntilVisible(tile, 200, scrollable: find.byType(Scrollable).last);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, -200)); // que no quede bajo la barra
    await tester.pumpAndSettle();
    await tester.fling(find.byType(Dismissible).last, const Offset(-500, 0), 1500);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));

    expect(find.text('Pollo con arroz'), findsNothing);
    final saved = (await SharedPreferences.getInstance()).getString('alacena_meals_v1');
    expect(saved, isNot(contains('Pollo con arroz')));
    expect(tester.takeException(), isNull);
  });
}
