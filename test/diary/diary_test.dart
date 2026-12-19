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
      final repo = LocalMealLogRepository();
      await repo.add(meal('a', now));
      await repo.add(meal('b', now));
      await repo.add(meal('ayer', now.subtract(const Duration(days: 1))));

      var today = await repo.mealsFor(now);
      expect(today.map((m) => m.id), ['a', 'b']);

      await repo.remove('a');
      today = await repo.mealsFor(now);
      expect(today.map((m) => m.id), ['b']);

      // Persiste: otra instancia lee lo mismo y el día anterior queda intacto.
      final again = LocalMealLogRepository();
      expect((await again.mealsFor(now)).map((m) => m.id), ['b']);
      expect(await again.mealsFor(now.subtract(const Duration(days: 1))), hasLength(1));
    });

    test('dos borrados seguidos sin esperar no se pisan', () async {
      final repo = LocalMealLogRepository();
      await repo.add(meal('a', now));
      await repo.add(meal('b', now));
      await repo.add(meal('c', now));
      await Future.wait([repo.remove('a'), repo.remove('b')]);
      expect((await LocalMealLogRepository().mealsFor(now)).map((m) => m.id), ['c']);
    });

    test('borrar un id inexistente no rompe nada', () async {
      final repo = LocalMealLogRepository();
      await repo.add(meal('a', now));
      await repo.remove('no-existe');
      expect(await repo.mealsFor(now), hasLength(1));
    });
  });

  test('DayLogCubit suma lo consumido y lo descuenta al borrar', () async {
    final cubit = DayLogCubit(repository: LocalMealLogRepository(), clock: () => now);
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
    // Pantalla alta: todo el Diario entra sin scroll.
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const AlacenaApp());
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    await tester.tap(find.text('Diario').last);
    await tester.pumpAndSettle();
    expect(find.text('Foto del plato'), findsOneWidget);
    expect(find.text('Buscar alimento'), findsOneWidget);
    expect(find.text('Anillos de hoy'), findsOneWidget);
    expect(find.text('Esta semana'), findsOneWidget);
    expect(find.textContaining('610/2.100 KCAL', findRichText: true), findsOneWidget); // anillo de calorías
    expect(find.text('1 de 1'), findsOneWidget); // días en déficit

    expect(find.text('Pollo con arroz'), findsOneWidget);
    await tester.fling(find.byType(Dismissible).last, const Offset(-500, 0), 1500);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 3));

    expect(find.text('Pollo con arroz'), findsNothing);
    expect(find.textContaining('0/2.100 KCAL', findRichText: true), findsOneWidget); // el anillo se descuenta
    final saved = (await SharedPreferences.getInstance()).getString('alacena_meals_v1');
    expect(saved, isNot(contains('Pollo con arroz')));
    expect(tester.takeException(), isNull);
  });
}
