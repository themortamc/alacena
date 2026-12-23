import 'dart:convert';
import 'dart:typed_data';

import 'package:alacena/models/models.dart';
import 'package:alacena/screens/capture/capture_request.dart';
import 'package:alacena/screens/capture/meal_result_screen.dart';
import 'package:alacena/screens/home/cubit/day_log_cubit.dart';
import 'package:alacena/screens/home/data/meal_log_repository.dart';
import 'package:alacena/services/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _wrap(Object json) => jsonEncode({
      'candidates': [
        {
          'content': {
            'parts': [
              {'text': jsonEncode(json)},
            ],
          },
        },
      ],
    });

/// Milanesa (150 g) + 200 g de puré de 75 kcal/100 g; en total suman [kcal].
String _geminiReply(int kcal) => _wrap({
      'kind': 'plato',
      'title': 'Milanesa con puré',
      'confidence': 'media',
      'items': [
        {'name': 'Milanesa', 'grams': 150, 'kcal': (kcal - 150) / 1.5, 'protein': 20, 'carbs': 20, 'fat': 18, 'fiber': 1, 'sodiumMg': 400},
        {'name': 'Puré', 'grams': 200, 'kcal': 75, 'protein': 2, 'carbs': 15, 'fat': 1, 'fiber': 1.5, 'sodiumMg': 150},
      ],
      'assumptions': ['Milanesa frita en aceite'],
      'question': {
        'text': '¿Frita o al horno?',
        'options': ['Frita', 'Al horno'],
      },
    });

Future<(AiOrchestratorService, List<String>)> _ai({int kcal = 700}) async {
  final prompts = <String>[];
  final config = AiConfigService();
  await config.update(mode: AiMode.geminiCloud, geminiApiKey: 'k');
  final client = MockClient((req) async {
    final body = jsonDecode(req.body) as Map<String, dynamic>;
    prompts.add(jsonEncode(body));
    return http.Response.bytes(utf8.encode(_geminiReply(kcal)), 200);
  });
  return (AiOrchestratorService(config: config, cloudAi: CloudAiClient(httpClient: client)), prompts);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  final photo = Uint8List.fromList([1, 2, 3]);

  /// Servicio con clave cuya API responde lo que diga [reply] para cada modelo.
  Future<(AiOrchestratorService, List<String>)> aiWith(http.Response Function(String model) reply, {http.Client? facts}) async {
    final models = <String>[];
    final config = AiConfigService();
    await config.update(mode: AiMode.geminiCloud, geminiApiKey: 'k');
    final client = MockClient((req) async {
      expect(req.headers['x-goog-api-key'], 'k');
      expect(req.url.query, isEmpty); // la clave no va en la URL
      final model = req.url.pathSegments.last.split(':').first;
      models.add(model);
      return reply(model);
    });
    return (
      AiOrchestratorService(
        config: config,
        cloudAi: CloudAiClient(httpClient: client),
        foodFacts: FoodFactsClient(httpClient: facts ?? MockClient((_) async => http.Response('', 404))),
      ),
      models,
    );
  }

  http.Response ok(String body) => http.Response.bytes(utf8.encode(body), 200);
  Matcher failsWith(String text) => throwsA(isA<AiFailure>().having((e) => e.message, 'message', contains(text)));

  group('Modelos de Gemini', () {
    test('usa el mejor y, si está saturado o retirado, el siguiente', () async {
      final (ai, models) = await aiWith((m) => switch (m) {
            'gemini-4-hydrogen' => http.Response('quota', 429),
            'gemini-helium' => http.Response('not found', 404),
            _ => ok(_geminiReply(700)),
          });
      final r = await ai.analyzeMealPlate(imageBytes: photo);
      expect(models, AiOrchestratorService.geminiModels.take(3));
      expect(r.engineUsed, 'gemini-3.8-flash');
      expect(r.usedFallback, isFalse);
    });

    test('con clave cargada, si todo falla avisa el motivo en vez de inventar un plato', () async {
      final (quota, tried) = await aiWith((_) => http.Response('quota', 429));
      await expectLater(quota.analyzeMealPlate(imageBytes: photo), failsWith('uso gratis'));
      expect(tried, AiOrchestratorService.geminiModels);
      final (badKey, once) = await aiWith((_) => http.Response('API_KEY_INVALID', 400));
      await expectLater(badKey.analyzeMealPlate(imageBytes: photo), failsWith('clave'));
      expect(once, hasLength(1)); // no insiste con una clave mala
      final (offline, _) = await aiWith((_) => throw http.ClientException('red'));
      await expectLater(offline.analyzeMealPlate(imageBytes: photo), failsWith('conexión'));
      final (empty, _) = await aiWith((_) => ok(_wrap({'kind': 'plato', 'title': 'Mesa', 'items': []})));
      await expectLater(empty.analyzeMealPlate(imageBytes: photo), failsWith('No encontramos comida'));
      expect(empty.isProcessing, isFalse);
    });
  });

  test('las cuentas las hace la app y descarta alimentos imposibles', () {
    final r = MealEstimate.tryParse({
      'title': 'Arroz con aceite',
      'items': [
        {'name': 'Arroz', 'grams': 180, 'kcal': 130, 'protein': 2.7, 'carbs': 28, 'fat': 0.3},
        {'name': 'Aceite', 'grams': '10', 'kcal': 884, 'protein': 0, 'carbs': 0, 'fat': 100},
        {'name': 'Imposible', 'grams': 100, 'kcal': 2000},
        {'name': 'Sin gramos', 'kcal': 100},
      ],
      'question': {'text': '¿Una sola opción?', 'options': ['Sí']},
    })!
        .toResult('x');
    expect(r.dailyNutrition.kcal, 322); // 234 + 88,4
    expect(r.dailyNutrition.fatGrams, 11);
    expect(r.dailyNutrition.fiberGrams, isNull); // nadie la informó
    expect(r.ingredients.map((i) => i.quantity), ['180 g', '10 g']);
    expect(r.question, isNull);
    expect(MealEstimate.tryParse({'dailyNutrition': {}}), isNull);
  });

  test('una corrección guardada llega al prompt de la próxima foto', () async {
    final (ai, prompts) = await _ai();
    await ai.rememberCorrection('Milanesa con puré', 'al horno, sin aceite');
    await ai.analyzeMealPlate(imageBytes: photo);
    expect(prompts.single, contains('Milanesa con puré: al horno, sin aceite'));
  });

  test('la descripción del usuario llega al prompt y se parsean las estadísticas completas', () async {
    final (ai, prompts) = await _ai();
    final r = await ai.analyzeMealPlate(
      imageBytes: Uint8List.fromList([1, 2]),
      notes: 'son 200 g de puré con manteca',
    );
    expect(prompts.single, contains('son 200 g de puré con manteca'));
    expect(prompts.single, contains('sin sesgo'));
    expect(prompts.single, contains('grasa de cocción'));
    expect(r.dailyNutrition.fiberGrams, 5);
    expect(r.dailyNutrition.sodiumMg, 900);
    expect(r.confidence, 'media');
    expect(r.assumptions, ['Milanesa frita en aceite']);
    expect(r.ingredients.first.kcal, 550);
  });

  test('sin descripción el prompt pide bajar la confianza', () async {
    final (ai, prompts) = await _ai();
    await ai.analyzeMealPlate(imageBytes: Uint8List.fromList([1]));
    expect(prompts.single, contains('no agregó descripción'));
  });

  test('campos extra ausentes quedan en null (compatibilidad)', () {
    final n = NutritionSummary.fromJson({'kcal': 100});
    expect(n.fiberGrams, isNull);
    expect(n.toJson().containsKey('sodiumMg'), isFalse);
  });

  testWidgets('la pantalla muestra el detalle, recalcula con más detalles y guarda la comida', (tester) async {
    // El servicio usa timers reales: se prepara fuera del reloj falso del test.
    final (ai, prompts, first) = (await tester.runAsync(() async {
      final (ai, prompts) = await _ai();
      return (ai, prompts, await ai.analyzeMealPlate(imageBytes: Uint8List.fromList([1])));
    }))!;
    final repo = MockMealLogRepository();
    final log = DayLogCubit(repository: repo);
    var done = false;

    await tester.pumpWidget(
      MaterialApp(
        home: MultiProvider(
          providers: [
            ChangeNotifierProvider<AiOrchestratorService>.value(value: ai),
            BlocProvider<DayLogCubit>.value(value: log),
          ],
          child: MealResultScreen(
            result: first,
            request: CaptureRequest(mode: ScanMode.meal, imageBytes: Uint8List.fromList([1]), notes: 'milanesa'),
            onDone: () => done = true,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('700'), findsOneWidget);
    expect(find.text('Sodio'), findsOneWidget);
    expect(find.text('900 mg'), findsOneWidget);
    expect(find.textContaining('Confianza de la estimación: media'), findsOneWidget);
    await tester.scrollUntilVisible(find.textContaining('Milanesa frita en aceite'), 200);
    expect(find.textContaining('Milanesa frita en aceite'), findsOneWidget);

    // Recalcular con más detalles: el texto nuevo viaja a la IA.
    await tester.scrollUntilVisible(find.text('¿Algo no cuadra?'), 200);
    await tester.ensureVisible(find.text('¿Algo no cuadra?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('¿Algo no cuadra?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('meal-extra')), 'con 2 cucharadas de aceite');
    await tester.ensureVisible(find.text('Recalcular'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Recalcular'));
    await tester.pumpAndSettle();
    expect(prompts.length, 2);
    expect(prompts.last, contains('con 2 cucharadas de aceite'));
    expect(prompts.last, contains('milanesa')); // conserva la descripción original

    // La duda de la IA se aclara con un toque.
    await tester.scrollUntilVisible(find.text('Al horno'), -200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Al horno'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Al horno'));
    await tester.pumpAndSettle();
    expect(prompts.last, contains('¿Frita o al horno? Al horno'));
    expect(prompts.last, contains('con 2 cucharadas de aceite')); // sin olvidar lo anterior

    // Comió la mitad del plato: se guarda la mitad de todo.
    // Hasta el total (arriba de los chips) para que la barra de título no los tape.
    await tester.scrollUntilVisible(find.byKey(const Key('meal-kcal')), -200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('eaten-0.5')));
    await tester.pump();
    expect(tester.widget<Text>(find.byKey(const Key('meal-kcal'))).data, '350');

    // Guardar en mis comidas.
    // Hasta "Descartar" (debajo del botón) para que el botón no quede al borde.
    await tester.scrollUntilVisible(find.text('Descartar'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar en mis comidas'));
    await tester.pumpAndSettle();
    expect(done, isTrue);
    final saved = await repo.mealsFor(DateTime.now());
    expect(saved.single.name, 'Milanesa con puré (½)');
    expect(saved.single.macros.kcal, 350);
    expect(saved.single.detail, allOf(contains('milanesa'), contains('Puré 200 g')));
    final remembered = (await SharedPreferences.getInstance()).getStringList('alacena_corrections_v1')!;
    expect(remembered.single, startsWith('Milanesa con puré: con 2 cucharadas de aceite; '));
  });

  test('LocalMealLogRepository guarda y separa por día', () async {
    final repo = LocalMealLogRepository();
    final now = DateTime.now();
    await repo.add(MealEntry(
      id: 'a', name: 'Ensalada', type: MealType.lunch, emoji: '🥗',
      eatenAt: now, macros: const Macros(kcal: 300, protein: 10, carbs: 20, fat: 15),
    ));
    expect((await repo.mealsFor(now)).single.name, 'Ensalada');
    expect(await repo.mealsFor(now.subtract(const Duration(days: 1))), isEmpty);
    // Persistió: otra instancia la ve.
    expect((await LocalMealLogRepository().mealsFor(now)).length, 1);
  });

  group('Paquetes', () {
    Map<String, Object?> package({bool labelRead = false, String? barcode, String? brand}) => {
          'kind': 'paquete',
          'title': 'Alfajor Jorgito negro',
          'confidence': 'media',
          'items': [
            {'name': 'Alfajor', 'grams': 50, 'kcal': 400, 'protein': 5, 'carbs': 60, 'fat': 15},
          ],
          'labelRead': labelRead,
          'barcode': barcode,
          'brand': brand,
          'servingSize': '1 alfajor (50 g)',
          'servingsPerPackage': 6,
          'warnings': ['Exceso en azúcares'],
        };
    const product = {
      'product_name': 'Alfajores Jorgito Negros',
      'brands': ['xx:Jorgito'],
      'serving_quantity': 55,
      'nutriments': {'energy-kcal_100g': 380, 'proteins_100g': 4, 'carbohydrates_100g': 62, 'fat_100g': 13, 'sodium_100g': 0.2},
    };

    test('con la tabla a la vista manda la etiqueta y no busca en la web', () async {
      final (ai, _) = await aiWith((_) => ok(_wrap(package(labelRead: true, barcode: '7790957000545'))),
          facts: MockClient((_) => fail('no debía buscar')));
      final r = await ai.analyzeMealPlate(imageBytes: photo);
      expect(r.isPackage, isTrue);
      expect(r.dailyNutrition.kcal, 200);
      expect(r.servingSize, '1 alfajor (50 g)');
      expect(r.servingsPerPackage, 6);
      expect(r.warnings, ['Exceso en azúcares']);
    });

    test('sin tabla usa la de Open Food Facts por código de barras', () async {
      final urls = <String>[];
      final (ai, _) = await aiWith((_) => ok(_wrap(package(barcode: '7790957000545'))), facts: MockClient((req) async {
        urls.add(req.url.path);
        return ok(jsonEncode({'product': product}));
      }));
      final r = await ai.analyzeMealPlate(imageBytes: photo);
      expect(urls.single, endsWith('/7790957000545.json'));
      expect(r.dailyNutrition.kcal, 209); // 55 g × 380
      expect(r.dailyNutrition.sodiumMg, 110);
      expect(r.confidence, 'alta');
      expect(r.assumptions.single, contains('Open Food Facts'));
    });

    test('sin código busca por marca; si no aparece, pide foto de la tabla', () async {
      final (found, _) = await aiWith((_) => ok(_wrap(package(brand: 'Jorgito'))),
          facts: MockClient((_) async => ok(jsonEncode({'hits': [product]}))));
      final r = await found.analyzeMealPlate(imageBytes: photo);
      expect(r.dailyNutrition.kcal, 209);
      expect(r.confidence, 'media');
      final (missing, _) = await aiWith((_) => ok(_wrap(package(brand: 'Jorgito'))));
      final e = await missing.analyzeMealPlate(imageBytes: photo);
      expect(e.dailyNutrition.kcal, 200); // queda la estimación de la IA
      expect(e.confidence, 'baja');
      expect(e.assumptions.first, contains('fotografíala'));
    });

    test('valida el código de barras y no confunde variedades', () {
      expect(FoodFactsClient.validBarcode('7790957000545'), isTrue);
      expect(FoodFactsClient.validBarcode('7790957000546'), isFalse);
      expect(FoodFactsClient.validBarcode('123'), isFalse);
      bool same(String title, String found) => FoodFactsClient.sameProduct(brand: 'La Serenísima', title: title, found: found);
      expect(same('Leche entera', 'Leche entera La Serenisima'), isTrue);
      expect(same('Leche entera', 'Leche zero lactosa La Serenisima'), isFalse);
      expect(same('Leche entera', 'Leche entera Sancor'), isFalse);
      expect(same('Dulce de leche', 'Yogur vainilla La Serenisima'), isFalse);
    });
  });

  testWidgets('paquete: las porciones multiplican lo mostrado y lo guardado', (tester) async {
    final m = AlacenaAnalysisResult.mock(mode: ScanMode.meal, packaged: true);
    // Igual al de ejemplo pero como si viniera de la IA (los de ejemplo no se guardan).
    final first = AlacenaAnalysisResult(
      mode: m.mode, engineUsed: 'gemini', usedFallback: false, summaryTitle: m.summaryTitle,
      ingredients: m.ingredients, meals: m.meals, shoppingList: m.shoppingList, tips: m.tips,
      dailyNutrition: m.dailyNutrition, currency: m.currency, estimatedShoppingCost: 0,
      confidence: m.confidence, assumptions: m.assumptions, isPackage: m.isPackage,
      servingSize: m.servingSize, servingsPerPackage: m.servingsPerPackage, warnings: m.warnings,
    );
    final repo = MockMealLogRepository();
    final log = DayLogCubit(repository: repo);
    await tester.pumpWidget(
      MaterialApp(
        home: MultiProvider(
          providers: [
            ChangeNotifierProvider<AiOrchestratorService>.value(value: AiOrchestratorService(config: AiConfigService())),
            BlocProvider<DayLogCubit>.value(value: log),
          ],
          child: MealResultScreen(
            result: first,
            request: const CaptureRequest(mode: ScanMode.meal, notes: 'x'),
            onDone: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Tu producto'), findsOneWidget);
    expect(find.text('130'), findsOneWidget);
    expect(find.text('Exceso en azúcares'), findsOneWidget);

    await tester.tap(find.byKey(const Key('portions-plus')));
    await tester.pump();
    expect(find.text('260'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Guardar en mis comidas'), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Guardar en mis comidas'));
    await tester.pumpAndSettle();
    final saved = await repo.mealsFor(DateTime.now());
    expect(saved.single.macros.kcal, 260);
    expect(saved.single.name, contains('(x2)'));
  });

  testWidgets('un resultado de ejemplo (sin clave de IA) no se puede guardar', (tester) async {
    final log = DayLogCubit(repository: MockMealLogRepository());
    await tester.pumpWidget(
      MaterialApp(
        home: MultiProvider(
          providers: [
            ChangeNotifierProvider<AiOrchestratorService>(create: (_) => AiOrchestratorService(config: AiConfigService())),
            BlocProvider<DayLogCubit>.value(value: log),
          ],
          child: MealResultScreen(
            result: AlacenaAnalysisResult.mock(mode: ScanMode.meal),
            request: CaptureRequest(mode: ScanMode.meal, imageBytes: Uint8List.fromList([1])),
            onDone: () {},
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.scrollUntilVisible(find.byKey(const Key('meal-demo-badge')), 200, scrollable: find.byType(Scrollable).first);
    expect(find.textContaining('no se guarda en tu diario'), findsOneWidget);
    expect(find.text('Guardar en mis comidas'), findsNothing);
    await log.close();
  });
}
