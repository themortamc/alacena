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

String _geminiReply(int kcal) => jsonEncode({
      'candidates': [
        {
          'content': {
            'parts': [
              {
                'text': jsonEncode({
                  'summaryTitle': 'Milanesa con puré',
                  'confidence': 'media',
                  'assumptions': ['Milanesa frita en aceite'],
                  'ingredients': [
                    {'name': 'Milanesa', 'quantity': '150 g', 'kcal': kcal - 150},
                    {'name': 'Puré', 'quantity': '200 g', 'kcal': 150},
                  ],
                  'meals': [],
                  'shoppingList': [],
                  'tips': [],
                  'dailyNutrition': {
                    'kcal': kcal,
                    'proteinGrams': 35,
                    'carbsGrams': 60,
                    'fatGrams': 30,
                    'fiberGrams': 4,
                    'sugarGrams': 3,
                    'saturatedFatGrams': 8,
                    'sodiumMg': 900,
                    'cholesterolMg': 120,
                    'grade': 'B',
                  },
                }),
              }
            ]
          }
        }
      ],
    });

Future<(AiOrchestratorService, List<String>)> _ai({int kcal = 700}) async {
  final prompts = <String>[];
  final config = AiConfigService();
  await config.update(mode: AiMode.geminiCloud, geminiApiKey: 'k');
  final client = MockClient((req) async {
    final body = jsonDecode(req.body) as Map<String, dynamic>;
    prompts.add(jsonEncode(body));
    return http.Response(_geminiReply(kcal), 200);
  });
  return (AiOrchestratorService(config: config, cloudAi: CloudAiClient(httpClient: client)), prompts);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('la descripción del usuario llega al prompt y se parsean las estadísticas completas', () async {
    final (ai, prompts) = await _ai();
    final r = await ai.analyzeMealPlate(
      imageBytes: Uint8List.fromList([1, 2]),
      notes: 'son 200 g de puré con manteca',
    );
    expect(prompts.single, contains('son 200 g de puré con manteca'));
    expect(r.dailyNutrition.fiberGrams, 4);
    expect(r.dailyNutrition.sodiumMg, 900);
    expect(r.dailyNutrition.cholesterolMg, 120);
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
    await tester.tap(find.text('¿Algo no cuadra?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('meal-extra')), 'con 2 cucharadas de aceite');
    await tester.tap(find.text('Recalcular'));
    await tester.pumpAndSettle();
    expect(prompts.length, 2);
    expect(prompts.last, contains('con 2 cucharadas de aceite'));
    expect(prompts.last, contains('milanesa')); // conserva la descripción original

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

  test('paquete: el prompt pide leer la etiqueta y se parsean porciones y avisos', () async {
    final prompts = <String>[];
    final config = AiConfigService();
    await config.update(mode: AiMode.geminiCloud, geminiApiKey: 'k');
    final client = MockClient((req) async {
      prompts.add(req.body);
      return http.Response(
        jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {
                    'text': jsonEncode({
                      'summaryTitle': 'Galletitas Don Mario',
                      'servingSize': '3 galletitas (28 g)',
                      'servingsPerPackage': 8,
                      'warnings': ['Exceso en azúcares'],
                      'ingredients': [{'name': 'Harina'}],
                      'dailyNutrition': {'kcal': 130, 'proteinGrams': 2, 'carbsGrams': 20, 'fatGrams': 5, 'sodiumMg': 95, 'grade': 'C'},
                    }),
                  }
                ]
              }
            }
          ],
        }),
        200,
      );
    });
    final ai = AiOrchestratorService(config: config, cloudAi: CloudAiClient(httpClient: client));
    final r = await ai.analyzeMealPlate(imageBytes: Uint8List.fromList([1]), notes: 'comí 4', packaged: true);
    expect(prompts.single, contains('tabla nutricional'));
    expect(prompts.single, contains('comí 4'));
    expect(r.isPackage, isTrue);
    expect(r.servingsPerPackage, 8);
    expect(r.warnings, ['Exceso en azúcares']);
    expect(r.ingredients.single.quantity, '');
    expect(r.dailyNutrition.scaled(2).kcal, 260);
    expect(r.dailyNutrition.scaled(2).sodiumMg, 190);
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
            request: const CaptureRequest(mode: ScanMode.meal, packaged: true, notes: 'x'),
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
