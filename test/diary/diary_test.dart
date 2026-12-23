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
        'alacena_profile_v1': '{"setupDone":true}',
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

    expect(find.text('Foto del plato'), findsNothing); // se registra solo con la cámara
    expect(find.text('Buscar alimento'), findsNothing);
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

  group('Peso y gasto real', () {
    test('las pesadas persisten, una por día, y las kcal se agrupan por día', () async {
      final repo = LocalMealLogRepository();
      await repo.setWeight(now, 80.4);
      await repo.setWeight(now, 80.1); // corrige la de hoy
      await repo.setWeight(now.subtract(const Duration(days: 3)), 81);
      final w = await LocalMealLogRepository().weights();
      expect(w, {DateTime(2026, 12, 19): 80.1, DateTime(2026, 12, 16): 81.0});

      await repo.add(meal('a', now, kcal: 400));
      await repo.add(meal('b', now, kcal: 700));
      await repo.add(meal('viejo', now.subtract(const Duration(days: 40))));
      expect(await repo.dailyKcal(now.subtract(const Duration(days: 27)), now), {DateTime(2026, 12, 19): 1100});
    });

    testWidgets('anotar el peso y usar la meta sugerida por el gasto real', (tester) async {
      // 3 semanas: come 2.000 kcal y baja ~0,45 kg/semana => gasto ≈ 2.500.
      final today = DateTime.now();
      final d0 = DateTime(today.year, today.month, today.day);
      final meals = <String>[];
      final weights = <String, double>{};
      for (var i = 21; i >= 1; i--) {
        final d = d0.subtract(Duration(days: i)).add(const Duration(hours: 13));
        meals.add('{"id":"m$i","name":"Plato","type":"lunch","emoji":"🍽️","eatenAt":"${d.toIso8601String()}","kcal":2000,"protein":150,"carbs":200,"fat":60}');
        if (i % 3 == 0) weights[d.toIso8601String().substring(0, 10)] = 80 - (21 - i) * 500 / 7700;
      }
      SharedPreferences.setMockInitialValues({
        'alacena_profile_v1': '{"setupDone":true}',
        'alacena_meals_v1': '[${meals.join(',')}]',
        'alacena_weights_v1': '{${weights.entries.map((e) => '"${e.key}":${e.value}').join(',')}}',
      });
      tester.view.physicalSize = const Size(800, 3600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const AlacenaApp());
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      // El peso se anota día por día en el Diario, como las comidas.
      expect(find.text('Peso'), findsOneWidget);
      expect(find.textContaining('Último: '), findsOneWidget);
      await tester.tap(find.byKey(const Key('log-weight')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('weight-field')), '200,5x');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('entre 30 y 300'), findsOneWidget); // valida
      await tester.enterText(find.byKey(const Key('weight-field')), '78,6');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('78,6', findRichText: true), findsOneWidget);
      expect(find.bySemanticsLabel('Corregir peso'), findsOneWidget);
      final saved = (await SharedPreferences.getInstance()).getString('alacena_weights_v1')!;
      expect(saved, contains('78.6'));

      // Un día pasado sin pesada: se puede anotar ese día.
      final ayer = d0.subtract(const Duration(days: 1));
      await tester.tap(find.text('${ayer.day}').first);
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Anotar peso'), findsOneWidget);

      // El gasto real y la meta sugerida viven en Perfil.
      await tester.tap(find.byKey(const Key('open-profile')));
      await tester.pumpAndSettle();
      expect(find.text('Gasto real'), findsWidgets);
      expect(find.textContaining('kcal como meta'), findsOneWidget);

      // Usar la meta sugerida: cambian las kcal, la proteína queda.
      await tester.tap(find.byKey(const Key('use-cut-goal')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));
      final profile = (await SharedPreferences.getInstance()).getString('alacena_profile_v1') ?? '';
      expect(profile, isNot(contains('"kcal":2100')));
      final def = ProfileSettings.defaultGoals;
      expect(profile, contains('"protein":${def.protein}')); // la proteína no se toca
      expect(profile, contains('"fat":${def.fat}'));
      expect(find.textContaining('kcal como meta'), findsNothing); // ya está aplicada
      expect(find.textContaining('20 % por debajo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
