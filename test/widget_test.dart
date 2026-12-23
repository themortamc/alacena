import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPicker;
import 'package:material_ui/material_ui.dart' show TextField;
import 'package:flutter/widgets.dart' show CustomScrollView, Key, Offset, Scrollable, Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:alacena/main.dart';
import 'package:alacena/models/models.dart';
import 'package:alacena/screens/home/data/profile_repository.dart';
import 'package:alacena/screens/home/domain/calorie_calculator.dart';

Future<void> _pumpAlacena(WidgetTester tester, [Map<String, Object> prefs = const {}]) async {
  SharedPreferences.setMockInitialValues({'alacena_profile_v1': '{"setupDone":true}', ...prefs});
  await tester.pumpWidget(const AlacenaApp());
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 200));
  }
}

void main() {
  testWidgets('Una sola pantalla: el Diario con la cámara flotante, sin pestañas ni botones verdes', (tester) async {
    await _pumpAlacena(tester);
    expect(find.text('Anillos de hoy'), findsOneWidget);
    expect(find.byKey(const Key('camera-button')), findsOneWidget);
    // Abajo a la izquierda de la columna (760 px centrados en 800).
    expect(tester.getTopLeft(find.byKey(const Key('camera-button'))).dx, closeTo(20 + 16, 0.01));
    for (final gone in ['Inicio', 'Restaurantes', 'Nutrición', 'Tips', 'TU DESPENSA', 'Cerrar sesión', 'Gasto real', 'Foto del plato', 'Buscar alimento']) {
      expect(find.text(gone), findsNothing, reason: gone);
    }
  });

  group('Primer uso', () {
    const body = BodyProfile(sex: Sex.male, age: 25, heightCm: 170, movement: DailyMovement.seated);

    /// Abre la rueda de [key], la gira [items] lugares y confirma.
    Future<void> spin(WidgetTester tester, String key, int items) async {
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      if (items != 0) {
        await tester.drag(find.byType(CupertinoPicker).first, Offset(0, -40.0 * items), warnIfMissed: false);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Listo'));
      await tester.pumpAndSettle();
    }

    Future<void> choose(WidgetTester tester) async {
      await tester.tap(find.text('Hombre'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Casi todo sentado'));
      await tester.tap(find.text('Casi todo sentado'));
      await tester.pumpAndSettle();
    }

    Future<void> save(WidgetTester tester) async {
      await tester.scrollUntilVisible(find.byKey(const Key('setup-save')), 200, scrollable: find.byType(Scrollable).last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('setup-save')));
      await tester.pumpAndSettle();
    }

    testWidgets('pide los datos, calcula las metas y anota el peso', (tester) async {
      await _pumpAlacena(tester, {'alacena_profile_v1': '{}'});
      expect(find.text('Tus datos'), findsWidgets);
      expect(find.byKey(const Key('camera-button')), findsNothing);

      // Sin todos los datos no se puede guardar.
      await save(tester);
      expect(find.byKey(const Key('camera-button')), findsNothing);
      await tester.drag(find.byType(CustomScrollView).last, const Offset(0, 900));
      await tester.pumpAndSettle();

      await spin(tester, 'setup-weight', 0);
      expect(find.text('70,0 kg'), findsOneWidget);
      await spin(tester, 'setup-height', 0);
      await spin(tester, 'setup-age', 0);
      await choose(tester);
      await save(tester);

      expect(find.text('Anillos de hoy'), findsOneWidget);
      final goals = CalorieCalculator.cutGoals(body, 70);
      final s = await LocalProfileRepository().load();
      expect(s.goals.kcal, goals.kcal);
      expect(s.body!.heightCm, 170);
      final weights = (await SharedPreferences.getInstance()).getString('alacena_weights_v1')!;
      expect(weights, contains('70'));
      expect(tester.takeException(), isNull);
    });

    testWidgets('con un peso ya anotado lo usa y no inventa una pesada de hoy', (tester) async {
      const old = '{"2026-12-01":66.0}';
      await _pumpAlacena(tester, {'alacena_profile_v1': '{}', 'alacena_weights_v1': old});
      expect(find.text('66,0 kg'), findsOneWidget);
      await spin(tester, 'setup-height', 5);
      expect(find.text('175 cm'), findsOneWidget);
      await spin(tester, 'setup-age', 0);
      await choose(tester);
      await save(tester);
      expect((await SharedPreferences.getInstance()).getString('alacena_weights_v1'), old);

      // Desde Perfil se cambia y se recalcula.
      await tester.tap(find.byKey(const Key('open-profile')));
      await tester.pumpAndSettle();
      expect(find.text('66,0 kg · 175 cm · 25 años · Casi todo sentado'), findsOneWidget);
      await tester.tap(find.byKey(const Key('edit-body')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Mucho tiempo de pie'));
      await tester.tap(find.text('Mucho tiempo de pie'));
      await tester.pumpAndSettle();
      final before = (await LocalProfileRepository().load()).goals.kcal;
      await save(tester);
      expect((await LocalProfileRepository().load()).goals.kcal, greaterThan(before));
      expect(find.textContaining('Mucho tiempo de pie'), findsOneWidget);
    });

    testWidgets('"Ahora no" entra al Diario y no vuelve a preguntar', (tester) async {
      await _pumpAlacena(tester, {'alacena_profile_v1': '{}'});
      await tester.tap(find.text('Ahora no'));
      await tester.pumpAndSettle();
      expect(find.text('Anillos de hoy'), findsOneWidget);
      expect((await LocalProfileRepository().load()).setupDone, isTrue);
    });
  });

  testWidgets('Perfil se abre desde el Diario, sin Cocina, y la meta de agua sale del peso', (tester) async {
    await _pumpAlacena(tester, {'alacena_weights_v1': '{"2026-12-01":78.5}'});
    await tester.tap(find.byKey(const Key('open-profile')));
    await tester.pumpAndSettle();
    expect(find.text('Perfil'), findsWidgets);
    for (final gone in ['Cocina', 'Cocino para', 'Dieta', 'Ingredientes que evito', 'Modo preciso']) {
      expect(find.text(gone), findsNothing, reason: gone);
    }
    await tester.scrollUntilVisible(find.text('2750 ml'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('2750 ml'), findsOneWidget); // 35 ml × 78,5 kg
    expect(find.textContaining('78,5 kg'), findsWidgets);
    expect(find.text('Gasto real'), findsWidgets); // el cálculo vive en Perfil
    await tester.pumpAndSettle(const Duration(seconds: 1)); // animaciones de entrada
  });

  testWidgets('Diario: la caminata se anota como el agua y agranda la meta del día', (tester) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pumpAlacena(tester, {'alacena_weights_v1': '{"2026-12-01":66}'});
    expect(find.textContaining('0/2.100 KCAL', findRichText: true), findsOneWidget);

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.bySemanticsLabel('Agregar 10 minutos'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Caminata · 30 min'), findsOneWidget);
    expect(find.text('≈ 3300 pasos · +62 kcal a tu meta'), findsOneWidget);
    expect(find.textContaining('0/2.162 KCAL', findRichText: true), findsOneWidget);

    // Tocando la tarjeta se elige directo en la rueda.
    await tester.tap(find.byKey(const Key('pick-walk')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CupertinoPicker), const Offset(0, -40.0 * 3), warnIfMissed: false);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();
    expect(find.text('Caminata · 45 min'), findsOneWidget);

    // Quitar vuelve la meta atrás.
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.bySemanticsLabel('Quitar 10 minutos'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Caminata'), findsOneWidget);
    expect(find.textContaining('0/2.100 KCAL', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Diario: el entreno se marca el día que se va y un toque repite el último', (tester) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final now = DateTime.now();
    final before = DateTime(now.year, now.month, now.day - 3).toIso8601String().substring(0, 10);
    await _pumpAlacena(tester, {
      'alacena_weights_v1': '{"2026-12-01":66}',
      'alacena_strength_v1': '{"$before":75}',
      'alacena_cardio_v1': '{"$before":20}',
    });
    // Faltar no suma nada.
    expect(find.textContaining('0/2.100 KCAL', findRichText: true), findsOneWidget);
    expect(find.text('Toca + para repetir: Fuerza 75 min · Cardio 20 min'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Anotar entreno'));
    await tester.pumpAndSettle();
    expect(find.text('Fuerza 75 min · Cardio 20 min'), findsOneWidget);
    expect(find.text('+262 kcal a tu meta'), findsOneWidget); // 173 + 89
    expect(find.textContaining('0/2.362 KCAL', findRichText: true), findsOneWidget);

    // Ese día fue más corto: se cambia en la rueda, 15 min menos de fuerza.
    await tester.tap(find.byKey(const Key('pick-training')));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CupertinoPicker).first, const Offset(0, 40.0 * 3), warnIfMissed: false);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();
    expect(find.text('Fuerza 60 min · Cardio 20 min'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Quitar entreno'));
    await tester.pumpAndSettle();
    expect(find.textContaining('0/2.100 KCAL', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Diario: el primer entreno se elige en la rueda', (tester) async {
    tester.view.physicalSize = const Size(800, 3200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pumpAlacena(tester);
    await tester.tap(find.bySemanticsLabel('Anotar entreno'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();
    expect(find.text('Fuerza 60 min'), findsOneWidget);
    expect(find.text('Toca para cambiar los minutos'), findsOneWidget); // sin peso no hay kcal
    expect(tester.takeException(), isNull);
  });

  testWidgets('Diario: una comida de antes se repite con un toque en el día elegido', (tester) async {
    tester.view.physicalSize = const Size(411, 1000); // la letra de prueba ocupa más
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await _pumpAlacena(tester, {
      'alacena_meals_v1': '[{"id":"a","name":"Milanesa con puré","type":"lunch","emoji":"x","eatenAt":"2026-12-01T13:00:00.000",'
          '"kcal":700,"protein":40,"carbs":60,"fat":30,"detail":"al horno"}]',
    });
    // Al abrir se ve todo lo que se anota, sin bajar.
    for (final key in ['log-weight', 'pick-water', 'pick-walk', 'pick-training']) {
      expect(tester.getRect(find.byKey(Key(key))).bottom, lessThan(840), reason: key);
    }
    // El área que responde al dedo mide unos 9 mm.
    expect(tester.getSize(find.byKey(const Key('log-weight'))), const Size(56, 56));

    await tester.tap(find.bySemanticsLabel('Repetir Milanesa con puré, 700 kcal'));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.textContaining('700/2.100 KCAL', findRichText: true), findsOneWidget);
    expect(find.byKey(const Key('repeat-meals')), findsNothing); // ya está en el día
    final saved = (await SharedPreferences.getInstance()).getString('alacena_meals_v1')!;
    expect('Milanesa con puré'.allMatches(saved), hasLength(2));
    expect('al horno'.allMatches(saved), hasLength(2));
    await tester.pump(const Duration(seconds: 2)); // se cierra el aviso
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('Perfil: se carga la clave de Gemini', (tester) async {
    await _pumpAlacena(tester);
    await tester.tap(find.byKey(const Key('open-profile')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Clave de Gemini'), 300, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Clave de Gemini'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'abc123');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Configurada'), findsOneWidget);
  });
}
